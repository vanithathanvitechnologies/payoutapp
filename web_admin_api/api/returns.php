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
    $investmentId = isset($_GET['investment_id']) ? (int)$_GET['investment_id'] : 0;
    $capitalType = normalizeCapitalType($_GET['capital_type'] ?? ($_GET['type'] ?? ''));
    $userId = isset($_GET['user_id']) ? (int)$_GET['user_id'] : 0;

    $sql = "SELECT r.*,
                   c.name AS customer_name,
                   c.mobile_no,
                   c.area,
                   c.capital_type,
                   i.initial_amount,
                   i.current_balance AS remaining_active_balance,
                   i.percentage_to_return,
                   u.full_name AS created_by_name
            FROM principal_returns r
            JOIN customers c ON r.customer_id = c.id
            JOIN investments i ON r.investment_id = i.id
            LEFT JOIN users u ON r.created_by_user_id = u.id
            WHERE 1=1";
    $params = [];

    if ($customerId > 0) {
        $sql .= " AND r.customer_id = ?";
        $params[] = $customerId;
    }
    if ($investmentId > 0) {
        $sql .= " AND r.investment_id = ?";
        $params[] = $investmentId;
    }
    if ($userId > 0) {
        $sql .= " AND c.created_by_user_id = ?";
        $params[] = $userId;
    }
    if (!empty($capitalType)) {
        $sql .= " AND c.capital_type = ?";
        $params[] = $capitalType;
    }

    $sql .= " ORDER BY r.return_date DESC, r.id DESC";
    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    $returns = $stmt->fetchAll();

    $totalReturned = 0;
    foreach ($returns as $r) {
        $totalReturned += (float)$r['return_amount'];
    }

    jsonResponse([
        'success' => true,
        'count' => count($returns),
        'total_returned_amount' => $totalReturned,
        'data' => $returns
    ]);

} elseif ($method === 'POST' && !$isPostUpdate && !$isPostDelete) {
    // Process a Principal Return / Repayment
    $investmentId = isset($input['investment_id']) ? (int)$input['investment_id'] : 0;
    $returnAmount = isset($input['return_amount']) ? (float)$input['return_amount'] : 0;
    $returnDate = !empty($input['return_date']) ? $input['return_date'] : date('Y-m-d');
    $paymentMode = trim($input['payment_mode'] ?? 'Cash');
    $referenceNo = trim($input['reference_no'] ?? '');
    $notes = trim($input['notes'] ?? '');
    $userId = isset($input['user_id']) ? (int)$input['user_id'] : 1;

    if ($investmentId <= 0 || $returnAmount <= 0) {
        jsonResponse(['success' => false, 'message' => 'Valid Investment ID and positive Return Amount are required'], 400);
    }

    try {
        $pdo->beginTransaction();

        // Lock investment row
        $stmt = $pdo->prepare("SELECT * FROM investments WHERE id = ? FOR UPDATE");
        $stmt->execute([$investmentId]);
        $inv = $stmt->fetch();

        if (!$inv) {
            jsonResponse(['success' => false, 'message' => 'Investment not found'], 404);
        }

        $prevBalance = (float)$inv['current_balance'];

        if ($returnAmount > $prevBalance) {
            jsonResponse([
                'success' => false,
                'message' => "Return amount (₹" . number_format($returnAmount, 2) . ") exceeds active principal balance (₹" . number_format($prevBalance, 2) . ")"
            ], 400);
        }

        $newBalance = $prevBalance - $returnAmount;
        $newStatus = ($newBalance <= 0) ? 'closed' : 'active';

        // 1. Update investment current balance
        $stmtUp = $pdo->prepare("UPDATE investments SET current_balance = ?, status = ? WHERE id = ?");
        $stmtUp->execute([$newBalance, $newStatus, $investmentId]);

        // 2. Insert into principal_returns
        $stmtIns = $pdo->prepare("INSERT INTO principal_returns
            (investment_id, customer_id, return_amount, previous_balance, new_balance, return_date, payment_mode, reference_no, notes, created_by_user_id)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)");
        $stmtIns->execute([
            $investmentId,
            $inv['customer_id'],
            $returnAmount,
            $prevBalance,
            $newBalance,
            $returnDate,
            $paymentMode,
            $referenceNo,
            $notes,
            $userId
        ]);
        $returnId = $pdo->lastInsertId();

        // 3. Update any upcoming pending payouts so that next month's payout calculates ONLY on the new remaining balance!
        // "5,00,000 ku mattum dhan next month la iruka payout generate aganum"
        if ($newBalance > 0) {
            $percentage = (float)$inv['percentage_to_return'];
            $newPercentageAmount = ($newBalance * $percentage) / 100.0;

            $stmtPayUp = $pdo->prepare("UPDATE payouts
                                       SET principal_amount = ?,
                                           percentage_amount = ?,
                                           notes = CONCAT(COALESCE(notes, ''), ' [Recalculated on active balance ₹', ?)
                                       WHERE investment_id = ? AND status = 'pending'");
            $stmtPayUp->execute([$newBalance, $newPercentageAmount, number_format($newBalance, 2), $investmentId]);
        } else {
            // If loan/investment is completely returned (balance 0), cancel any unaccrued future pending payouts
            $stmtPayCancel = $pdo->prepare("UPDATE payouts
                                           SET status = 'cancelled',
                                               notes = 'Cancelled due to full principal repayment'
                                           WHERE investment_id = ? AND status = 'pending'");
            $stmtPayCancel->execute([$investmentId]);
        }

        $pdo->commit();

        jsonResponse([
            'success' => true,
            'message' => 'Principal return processed successfully',
            'return_id' => (int)$returnId,
            'previous_balance' => $prevBalance,
            'return_amount' => $returnAmount,
            'new_balance' => $newBalance,
            'new_monthly_payout' => ($newBalance > 0) ? ($newBalance * (float)$inv['percentage_to_return'] / 100.0) : 0
        ], 201);

    } catch (Exception $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        jsonResponse(['success' => false, 'message' => 'Error: ' . $e->getMessage()], 500);
    }
} elseif ($method === 'PUT' || $isPostUpdate) {
    $returnId = (int)($input['id'] ?? ($input['return_id'] ?? 0));
    if ($returnId <= 0) {
        jsonResponse(['success' => false, 'message' => 'Valid Return ID is required'], 400);
    }

    try {
        $returnDate = !empty($input['return_date']) ? $input['return_date'] : date('Y-m-d');
        $paymentMode = trim($input['payment_mode'] ?? 'Cash');
        $referenceNo = trim($input['reference_no'] ?? '');
        $notes = trim($input['notes'] ?? '');

        $stmtUp = $pdo->prepare("UPDATE principal_returns 
                                 SET return_date = ?, payment_mode = ?, reference_no = ?, notes = ? 
                                 WHERE id = ?");
        $stmtUp->execute([$returnDate, $paymentMode, $referenceNo, $notes, $returnId]);

        jsonResponse([
            'success' => true,
            'message' => 'Principal return record updated successfully',
            'return_id' => $returnId
        ]);
    } catch (Exception $e) {
        jsonResponse(['success' => false, 'message' => 'Failed to update return: ' . $e->getMessage()], 500);
    }
} elseif ($method === 'DELETE' || $isPostDelete) {
    $returnId = (int)($input['id'] ?? ($input['return_id'] ?? ($_GET['id'] ?? 0)));
    if ($returnId <= 0) {
        jsonResponse(['success' => false, 'message' => 'Valid Return ID is required'], 400);
    }

    try {
        $pdo->beginTransaction();

        $stmt = $pdo->prepare("SELECT * FROM principal_returns WHERE id = ?");
        $stmt->execute([$returnId]);
        $ret = $stmt->fetch();

        if (!$ret) {
            jsonResponse(['success' => false, 'message' => 'Return record not found'], 404);
        }

        // Restore investment current_balance
        $stmtUp = $pdo->prepare("UPDATE investments SET current_balance = current_balance + ?, status = 'active' WHERE id = ?");
        $stmtUp->execute([$ret['return_amount'], $ret['investment_id']]);

        // Recalculate pending payouts
        $stmtInv = $pdo->prepare("SELECT current_balance, percentage_to_return FROM investments WHERE id = ?");
        $stmtInv->execute([$ret['investment_id']]);
        $inv = $stmtInv->fetch();
        if ($inv) {
            $bal = (float)$inv['current_balance'];
            $pct = (float)$inv['percentage_to_return'];
            $pAmt = ($bal * $pct) / 100.0;
            $stmtPay = $pdo->prepare("UPDATE payouts SET principal_amount = ?, percentage_amount = ?, status = 'pending' WHERE investment_id = ? AND status IN ('pending', 'cancelled')");
            $stmtPay->execute([$bal, $pAmt, $ret['investment_id']]);
        }

        $stmtDel = $pdo->prepare("DELETE FROM principal_returns WHERE id = ?");
        $stmtDel->execute([$returnId]);

        $pdo->commit();

        jsonResponse([
            'success' => true,
            'message' => 'Return record deleted and principal balance restored successfully'
        ]);
    } catch (Exception $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        jsonResponse(['success' => false, 'message' => 'Failed to delete return: ' . $e->getMessage()], 500);
    }
}
} catch (Throwable $e) {
    jsonResponse(['success' => false, 'message' => 'Server error: ' . $e->getMessage()], 500);
}
