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
    $isPostUpdate = ($method === 'POST' && ($action === 'update' || ($action === '' && !empty($input['id']) && empty($input['initial_amount']))));
    $isPostDelete = ($method === 'POST' && $action === 'delete');

    if ($method === 'GET') {
        $customerId = isset($_GET['id']) ? (int)$_GET['id'] : 0;

        if ($customerId > 0) {
            // Single customer details with all investments
            $stmt = $pdo->prepare("SELECT * FROM customers WHERE id = ?");
            $stmt->execute([$customerId]);
            $customer = $stmt->fetch();

            if (!$customer) {
                jsonResponse(['success' => false, 'message' => 'Customer not found'], 404);
            }

            // Fetch customer's investments
            $stmtInv = $pdo->prepare("SELECT * FROM investments WHERE customer_id = ? ORDER BY id DESC");
            $stmtInv->execute([$customerId]);
            $investments = $stmtInv->fetchAll();

            // Fetch customer's payouts
            $stmtPay = $pdo->prepare("SELECT * FROM payouts WHERE customer_id = ? ORDER BY due_date DESC");
            $stmtPay->execute([$customerId]);
            $payouts = $stmtPay->fetchAll();

            // Fetch customer's returns
            $stmtRet = $pdo->prepare("SELECT * FROM principal_returns WHERE customer_id = ? ORDER BY return_date DESC");
            $stmtRet->execute([$customerId]);
            $returns = $stmtRet->fetchAll();

            $customer['investments'] = $investments;
            $customer['payouts'] = $payouts;
            $customer['returns'] = $returns;

            jsonResponse(['success' => true, 'data' => $customer]);
        } else {
            // List all customers with aggregate metrics
            $search = trim($_GET['search'] ?? '');
            $capitalType = normalizeCapitalType($_GET['capital_type'] ?? ($_GET['type'] ?? ''));
            $userId = isset($_GET['user_id']) ? (int)$_GET['user_id'] : 0;

            $sql = "SELECT c.id, c.name, c.mobile_no, c.area, c.address, c.capital_type, c.created_at, c.updated_at,
                        COALESCE(SUM(i.initial_amount), 0) AS total_invested,
                        COALESCE(SUM(i.current_balance), 0) AS active_principal,
                        COUNT(i.id) AS total_investments
                    FROM customers c
                    LEFT JOIN investments i ON c.id = i.customer_id AND i.status = 'active'
                    WHERE 1=1";

            $params = [];
            if ($userId > 0) {
                $sql .= " AND c.created_by_user_id = ?";
                $params[] = $userId;
            }
            if (!empty($capitalType)) {
                $sql .= " AND c.capital_type = ?";
                $params[] = $capitalType;
            }
            if (!empty($search)) {
                $sql .= " AND (c.name LIKE ? OR c.mobile_no LIKE ? OR c.area LIKE ?)";
                array_push($params, "%{$search}%", "%{$search}%", "%{$search}%");
            }

            $sql .= " GROUP BY c.id, c.name, c.mobile_no, c.area, c.address, c.capital_type, c.created_at, c.updated_at ORDER BY c.id DESC";
            $stmt = $pdo->prepare($sql);
            $stmt->execute($params);
            $customers = $stmt->fetchAll();

            // Attach investment details to each customer
            foreach ($customers as &$c) {
                $stmtInv = $pdo->prepare("SELECT * FROM investments WHERE customer_id = ? ORDER BY id DESC");
                $stmtInv->execute([$c['id']]);
                $c['investments'] = $stmtInv->fetchAll();
            }

            jsonResponse([
                'success' => true,
                'total_count' => count($customers),
                'data' => $customers
            ]);
        }
    } elseif ($method === 'POST' && !$isPostUpdate && !$isPostDelete) {
        // Add new customer & optional initial investment
        $name = trim($input['name'] ?? '');
        $mobile_no = trim($input['mobile_no'] ?? '');
        $area = trim($input['area'] ?? '');
        $address = trim($input['address'] ?? '');
        $capitalType = normalizeCapitalType($input['capital_type'] ?? ($input['type'] ?? ''), false);

        if (empty($name) || empty($mobile_no) || empty($area)) {
            jsonResponse(['success' => false, 'message' => 'Name, Mobile No, and Area are required'], 400);
        }

        try {
            $pdo->beginTransaction();

            $userId = isset($input['user_id']) ? (int)$input['user_id'] : 0;
            $stmt = $pdo->prepare("INSERT INTO customers (name, mobile_no, area, address, capital_type, created_by_user_id) VALUES (?, ?, ?, ?, ?, ?)");
            $stmt->execute([$name, $mobile_no, $area, $address, $capitalType, $userId ?: null]);
            $customerId = $pdo->lastInsertId();

            // Optional initial investment
            $rawAmount = $input['initial_amount'] ?? 0;
            if (is_string($rawAmount)) {
                $rawAmount = str_replace([',', ' ', '₹'], '', $rawAmount);
            }
            $initialAmount = (float)$rawAmount;

            $rawPercentage = $input['percentage_to_return'] ?? 0;
            if (is_string($rawPercentage)) {
                $rawPercentage = str_replace([',', ' ', '%'], '', $rawPercentage);
            }
            $percentage = (float)$rawPercentage;

            $investDate = !empty($input['investment_date']) ? $input['investment_date'] : date('Y-m-d');
            $offset = isset($input['payout_day_offset']) ? (int)$input['payout_day_offset'] : 2;
            $notes = trim($input['notes'] ?? '');

            $investmentId = null;
            if ($initialAmount > 0 && $percentage > 0) {
                $stmtInv = $pdo->prepare("INSERT INTO investments (customer_id, initial_amount, current_balance, percentage_to_return, investment_date, payout_day_offset, status, notes)
                                         VALUES (?, ?, ?, ?, ?, ?, 'active', ?)");
                $stmtInv->execute([$customerId, $initialAmount, $initialAmount, $percentage, $investDate, $offset, $notes]);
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

                $percentageAmount = ($initialAmount * $percentage) / 100.0;

                $stmtPay = $pdo->prepare("INSERT INTO payouts (investment_id, customer_id, due_date, principal_amount, percentage_value, percentage_amount, paid_amount, status, notes)
                                         VALUES (?, ?, ?, ?, ?, ?, 0.00, 'pending', ?)");
                $stmtPay->execute([$investmentId, $customerId, $dueDate, $initialAmount, $percentage, $percentageAmount, 'First monthly payout']);
            }

            $pdo->commit();

            jsonResponse([
                'success' => true,
                'message' => ($capitalType === 'investment' ? 'Investment' : 'Investor') . ' created successfully',
                'customer_id' => (int)$customerId,
                'capital_type' => $capitalType,
                'investment_id' => $investmentId ? (int)$investmentId : null
            ], 201);

        } catch (Exception $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonResponse(['success' => false, 'message' => 'Failed to create customer: ' . $e->getMessage()], 500);
        }
    } elseif ($method === 'PUT' || $isPostUpdate) {
        $customerId = (int)($input['id'] ?? ($input['customer_id'] ?? 0));
        $name = trim($input['name'] ?? '');
        $mobile_no = trim($input['mobile_no'] ?? '');
        $area = trim($input['area'] ?? '');
        $address = trim($input['address'] ?? '');

        if ($customerId <= 0 || empty($name) || empty($mobile_no) || empty($area)) {
            jsonResponse(['success' => false, 'message' => 'Valid Customer ID, Name, Mobile, and Area are required'], 400);
        }

        try {
            $stmt = $pdo->prepare("UPDATE customers SET name = ?, mobile_no = ?, area = ?, address = ? WHERE id = ?");
            $stmt->execute([$name, $mobile_no, $area, $address, $customerId]);

            jsonResponse([
                'success' => true,
                'message' => 'Investor updated successfully',
                'customer_id' => $customerId
            ]);
        } catch (Exception $e) {
            jsonResponse(['success' => false, 'message' => 'Failed to update investor: ' . $e->getMessage()], 500);
        }
    } elseif ($method === 'DELETE' || $isPostDelete) {
        $customerId = (int)($input['id'] ?? ($input['customer_id'] ?? ($_GET['id'] ?? 0)));

        if ($customerId <= 0) {
            jsonResponse(['success' => false, 'message' => 'Valid Customer ID is required'], 400);
        }

        try {
            // Business Rule Check: Cannot delete if any investment has paid payouts and active principal
            $stmtCheck = $pdo->prepare("SELECT COUNT(*) as paid_active_count 
                                         FROM payouts p 
                                         JOIN investments i ON p.investment_id = i.id 
                                         WHERE i.customer_id = ? AND (p.status = 'paid' OR p.paid_amount > 0) AND i.current_balance > 0");
            $stmtCheck->execute([$customerId]);
            $row = $stmtCheck->fetch();

            if ((int)($row['paid_active_count'] ?? 0) > 0) {
                jsonResponse([
                    'success' => false,
                    'message' => 'Cannot delete investor: Monthly payouts have started and principal is not yet returned.'
                ], 400);
            }

            $stmtDel = $pdo->prepare("DELETE FROM customers WHERE id = ?");
            $stmtDel->execute([$customerId]);

            jsonResponse([
                'success' => true,
                'message' => 'Investor deleted successfully'
            ]);
        } catch (Exception $e) {
            jsonResponse(['success' => false, 'message' => 'Failed to delete investor: ' . $e->getMessage()], 500);
        }
    } else {
        jsonResponse(['success' => false, 'message' => 'Invalid request method'], 405);
    }
} catch (Throwable $e) {
    jsonResponse(['success' => false, 'message' => 'Server error: ' . $e->getMessage()], 500);
}
