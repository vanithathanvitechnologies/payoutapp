<?php
require_once __DIR__ . '/../config/db.php';

header('Content-Type: application/json; charset=utf-8');

if (!function_exists('normalizeCapitalType')) {
    function normalizeCapitalType($value, $allowEmpty = true) {
        $value = strtolower(trim((string)($value ?? '')));
        if (in_array($value, ['investor', 'investment'], true)) {
            return $value;
        }
        return $allowEmpty ? '' : 'investor';
    }
}

try {
    $method = $_SERVER['REQUEST_METHOD'];

    // Read body once so POST requests can be routed by `action` (create / update / delete)
    $input = ($method === 'GET') ? [] : getJsonInput();
    $action = strtolower(trim($input['action'] ?? ''));
    $isPostUpdate = ($method === 'POST' && $action === 'update');
    $isPostDelete = ($method === 'POST' && $action === 'delete');

    if ($method === 'GET') {
        $customerId = isset($_GET['customer_id']) ? (int)$_GET['customer_id'] : 0;
        $capitalType = normalizeCapitalType($_GET['capital_type'] ?? ($_GET['type'] ?? ''));
        $userId = isset($_GET['user_id']) ? (int)$_GET['user_id'] : 0;
        
        $sql = "SELECT i.*, c.name AS customer_name, c.mobile_no, c.area, c.capital_type
                FROM investments i
                JOIN customers c ON i.customer_id = c.id
                WHERE 1=1";
        $params = [];

        if ($userId > 0) {
            $sql .= " AND c.created_by_user_id = ?";
            $params[] = $userId;
        }
        if ($customerId > 0) {
            $sql .= " AND i.customer_id = ?";
            $params[] = $customerId;
        }
        if (!empty($capitalType)) {
            $sql .= " AND c.capital_type = ?";
            $params[] = $capitalType;
        }

        $sql .= " ORDER BY i.id DESC";
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        $investments = $stmt->fetchAll();

        jsonResponse([
            'success' => true,
            'count' => count($investments),
            'data' => $investments
        ]);

    } elseif ($method === 'POST' && !$isPostUpdate && !$isPostDelete) {
        $customerId = isset($input['customer_id']) ? (int)$input['customer_id'] : 0;
        
        $rawAmount = $input['initial_amount'] ?? ($input['amount'] ?? 0);
        if (is_string($rawAmount)) {
            $rawAmount = str_replace([',', ' ', '₹'], '', $rawAmount);
        }
        $amount = (float)$rawAmount;

        $rawPercentage = $input['percentage_to_return'] ?? ($input['percentage'] ?? 0);
        if (is_string($rawPercentage)) {
            $rawPercentage = str_replace([',', ' ', '%'], '', $rawPercentage);
        }
        $percentage = (float)$rawPercentage;

        $investDate = !empty($input['investment_date']) ? $input['investment_date'] : date('Y-m-d');
        $offset = isset($input['payout_day_offset']) ? (int)$input['payout_day_offset'] : 2;
        $notes = trim($input['notes'] ?? '');

        if ($customerId <= 0 || $amount <= 0 || $percentage <= 0) {
            jsonResponse(['success' => false, 'message' => 'Customer ID, Amount, and Percentage are required'], 400);
        }

        try {
            $pdo->beginTransaction();

            // Verify customer exists
            $stmtC = $pdo->prepare("SELECT id FROM customers WHERE id = ?");
            $stmtC->execute([$customerId]);
            if (!$stmtC->fetch()) {
                jsonResponse(['success' => false, 'message' => 'Customer does not exist'], 404);
            }

            $stmt = $pdo->prepare("INSERT INTO investments (customer_id, initial_amount, current_balance, percentage_to_return, investment_date, payout_day_offset, status, notes)
                                   VALUES (?, ?, ?, ?, ?, ?, 'active', ?)");
            $stmt->execute([$customerId, $amount, $amount, $percentage, $investDate, $offset, $notes]);
            $investmentId = $pdo->lastInsertId();

            // Calculate first payout due date (next month on investment date + offset)
            $firstPayoutInput = trim((string)($input['first_payout_date'] ?? ''));
            if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $firstPayoutInput)) {
                $dueDate = $firstPayoutInput;
            } else {
                $invDt = new DateTime($investDate);
                $anchorDt = (clone $invDt)->modify("+{$offset} days");
                $nextMonthDt = new DateTime($invDt->format('Y-m-01'));
                $nextMonthDt->modify('+1 month');
                $daysInMonth = (int)$nextMonthDt->format('t');
                $finalDay = min((int)$anchorDt->format('j'), $daysInMonth);
                $dueDate = sprintf(
                    '%04d-%02d-%02d',
                    (int)$nextMonthDt->format('Y'),
                    (int)$nextMonthDt->format('m'),
                    $finalDay
                );
            }

            $percentageAmount = ($amount * $percentage) / 100.0;

            $stmtPay = $pdo->prepare("INSERT INTO payouts (investment_id, customer_id, due_date, principal_amount, percentage_value, percentage_amount, paid_amount, status, notes)
                                     VALUES (?, ?, ?, ?, ?, ?, 0.00, 'pending', ?)");
            $stmtPay->execute([$investmentId, $customerId, $dueDate, $amount, $percentage, $percentageAmount, 'Auto generated payout']);

            $pdo->commit();

            jsonResponse([
                'success' => true,
                'message' => 'New investment added successfully',
                'investment_id' => (int)$investmentId,
                'first_payout_due' => $dueDate
            ], 201);

        } catch (Exception $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonResponse(['success' => false, 'message' => 'Failed to add investment: ' . $e->getMessage()], 500);
        }
    } elseif ($method === 'PUT' || $isPostUpdate) {
        $investmentId = (int)($input['id'] ?? ($input['investment_id'] ?? 0));
        $rawAmount = $input['initial_amount'] ?? ($input['amount'] ?? 0);
        if (is_string($rawAmount)) {
            $rawAmount = str_replace([',', ' ', '₹'], '', $rawAmount);
        }
        $amount = (float)$rawAmount;

        $rawPercentage = $input['percentage_to_return'] ?? ($input['percentage'] ?? 0);
        if (is_string($rawPercentage)) {
            $rawPercentage = str_replace([',', ' ', '%'], '', $rawPercentage);
        }
        $percentage = (float)$rawPercentage;

        $investDate = !empty($input['investment_date']) ? $input['investment_date'] : date('Y-m-d');
        $notes = trim($input['notes'] ?? '');

        if ($investmentId <= 0 || $amount <= 0 || $percentage <= 0) {
            jsonResponse(['success' => false, 'message' => 'Valid Investment ID, Amount, and Percentage are required'], 400);
        }

        try {
            $stmt = $pdo->prepare("UPDATE investments 
                                   SET initial_amount = ?, current_balance = ?, percentage_to_return = ?, investment_date = ?, notes = ? 
                                   WHERE id = ?");
            $stmt->execute([$amount, $amount, $percentage, $investDate, $notes, $investmentId]);

            jsonResponse([
                'success' => true,
                'message' => 'Investment updated successfully',
                'investment_id' => $investmentId
            ]);
        } catch (Exception $e) {
            jsonResponse(['success' => false, 'message' => 'Failed to update investment: ' . $e->getMessage()], 500);
        }
    } elseif ($method === 'DELETE' || $isPostDelete) {
        $investmentId = (int)($input['id'] ?? ($input['investment_id'] ?? ($_GET['id'] ?? 0)));

        if ($investmentId <= 0) {
            jsonResponse(['success' => false, 'message' => 'Valid Investment ID is required'], 400);
        }

        try {
            // Check business rule: Cannot delete if paid payouts exist and principal not returned
            $stmtCheck = $pdo->prepare("SELECT COUNT(*) as paid_count, i.current_balance 
                                         FROM payouts p 
                                         JOIN investments i ON p.investment_id = i.id 
                                         WHERE p.investment_id = ? AND (p.status = 'paid' OR p.paid_amount > 0)");
            $stmtCheck->execute([$investmentId]);
            $row = $stmtCheck->fetch();

            if ((int)($row['paid_count'] ?? 0) > 0 && (float)($row['current_balance'] ?? 0) > 0) {
                jsonResponse([
                    'success' => false,
                    'message' => 'Cannot delete investment: Payouts have already been disbursed for this investment.'
                ], 400);
            }

            $stmtDel = $pdo->prepare("DELETE FROM investments WHERE id = ?");
            $stmtDel->execute([$investmentId]);

            jsonResponse([
                'success' => true,
                'message' => 'Investment deleted successfully'
            ]);
        } catch (Exception $e) {
            jsonResponse(['success' => false, 'message' => 'Failed to delete investment: ' . $e->getMessage()], 500);
        }
    } else {
        jsonResponse(['success' => false, 'message' => 'Invalid request method'], 405);
    }
} catch (Throwable $e) {
    jsonResponse(['success' => false, 'message' => 'Server error: ' . $e->getMessage()], 500);
}
