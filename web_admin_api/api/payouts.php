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

if ($method === 'GET') {
    $status = trim($_GET['status'] ?? '');
    $filter = trim($_GET['filter'] ?? ''); // today, next_week, this_month
    $customerId = isset($_GET['customer_id']) ? (int)$_GET['customer_id'] : 0;
    $capitalType = normalizeCapitalType($_GET['capital_type'] ?? ($_GET['type'] ?? ''));
    $userId = isset($_GET['user_id']) ? (int)$_GET['user_id'] : 0;

    $sql = "SELECT p.*,
                   c.name AS customer_name,
                   c.mobile_no,
                   c.area,
                   c.capital_type,
                   i.initial_amount,
                   i.current_balance,
                   i.investment_date,
                   i.payout_day_offset,
                   u.full_name AS paid_by_name
            FROM payouts p
            JOIN customers c ON p.customer_id = c.id
            JOIN investments i ON p.investment_id = i.id
            LEFT JOIN users u ON p.paid_by_user_id = u.id
            WHERE 1=1";
    $params = [];

    $startMonth = date('Y-m-01');
    $endMonth = date('Y-m-t');

    if (!empty($status) && in_array($status, ['pending', 'paid', 'cancelled'])) {
        $sql .= " AND p.status = ?";
        $params[] = $status;

        // Pending rule: Show only current month's due for active investments;
        // once paid for the current month, do NOT appear in pending list!
        if ($status === 'pending') {
            $sql .= " AND i.status = 'active' AND i.current_balance > 0";
            if ($filter !== 'next_week') {
                $sql .= " AND p.due_date >= ? AND p.due_date <= ?";
                $params[] = $startMonth;
                $params[] = $endMonth;
            }
            $sql .= " AND p.investment_id NOT IN (
                SELECT investment_id FROM payouts 
                WHERE status = 'paid' 
                  AND due_date >= ? 
                  AND due_date <= ?
            )";
            $params[] = $startMonth;
            $params[] = $endMonth;
        }
    }

    if ($customerId > 0) {
        $sql .= " AND p.customer_id = ?";
        $params[] = $customerId;
    }

    if ($userId > 0) {
        $sql .= " AND c.created_by_user_id = ?";
        $params[] = $userId;
    }
    if (!empty($capitalType)) {
        $sql .= " AND c.capital_type = ?";
        $params[] = $capitalType;
    }

    $today = date('Y-m-d');

    // Date filters: today, next_week, this_month
    if ($filter === 'today') {
        $sql .= " AND p.due_date = ?";
        $params[] = $today;
    } elseif ($filter === 'next_week') {
        $next7Days = date('Y-m-d', strtotime('+7 days'));
        $sql .= " AND p.due_date >= ? AND p.due_date <= ?";
        $params[] = $today;
        $params[] = $next7Days;
    } elseif ($filter === 'this_month') {
        $sql .= " AND p.due_date >= ? AND p.due_date <= ?";
        $params[] = $startMonth;
        $params[] = $endMonth;
    }

    $sql .= " ORDER BY p.due_date ASC, p.id DESC";
    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    $payouts = $stmt->fetchAll();

    // Calculate totals for response summary
    $totalPendingAmount = 0;
    $totalPaidAmount = 0;
    foreach ($payouts as $p) {
        if ($p['status'] === 'pending') {
            $totalPendingAmount += (float)$p['percentage_amount'];
        } elseif ($p['status'] === 'paid') {
            $totalPaidAmount += (float)$p['paid_amount'];
        }
    }

    jsonResponse([
        'success' => true,
        'count' => count($payouts),
        'total_pending_amount' => $totalPendingAmount,
        'total_paid_amount' => $totalPaidAmount,
        'filter_applied' => $filter ?: 'all',
        'data' => $payouts
    ]);

} elseif ($method === 'POST') {
    // Action: mark_paid
    $input = getJsonInput();
    $action = $input['action'] ?? 'mark_paid';

    if ($action === 'mark_paid') {
        $payoutId = isset($input['payout_id']) ? (int)$input['payout_id'] : 0;
        $paymentDate = !empty($input['payment_date']) ? $input['payment_date'] : date('Y-m-d');
        $paymentMode = trim($input['payment_mode'] ?? 'Cash');
        $paidAmount = isset($input['paid_amount']) ? (float)$input['paid_amount'] : 0;
        $paymentRef = trim($input['payment_reference'] ?? ($input['reference_no'] ?? ''));
        $notes = trim($input['notes'] ?? '');
        $userId = isset($input['paid_by_user_id']) ? (int)$input['paid_by_user_id'] : 1;

        if ($payoutId <= 0) {
            jsonResponse(['success' => false, 'message' => 'Valid Payout ID is required'], 400);
        }

        try {
            $pdo->beginTransaction();

            // Fetch current payout and related investment
            $stmt = $pdo->prepare("SELECT p.*, i.current_balance, i.percentage_to_return, i.investment_date, i.payout_day_offset, i.status AS inv_status
                                   FROM payouts p
                                   JOIN investments i ON p.investment_id = i.id
                                   WHERE p.id = ?");
            $stmt->execute([$payoutId]);
            $payout = $stmt->fetch();

            if (!$payout && $payoutId >= 9000) {
                $targetInvId = $payoutId - 9000;
                $targetMonthStart = date('Y-m-01', strtotime($paymentDate));
                $targetMonthEnd = date('Y-m-t', strtotime($paymentDate));
                $stmtFind = $pdo->prepare("SELECT i.*, p.id as existing_payout_id, i.status AS inv_status
                                           FROM investments i
                                           LEFT JOIN payouts p ON p.investment_id = i.id
                                               AND p.status = 'pending'
                                               AND p.due_date >= ?
                                               AND p.due_date <= ?
                                           WHERE i.id = ?");
                $stmtFind->execute([$targetMonthStart, $targetMonthEnd, $targetInvId]);
                $found = $stmtFind->fetch();
                if ($found) {
                    if (!empty($found['existing_payout_id'])) {
                        $payoutId = (int)$found['existing_payout_id'];
                        $stmt->execute([$payoutId]);
                        $payout = $stmt->fetch();
                    } else {
                        $pctAmt = ((float)$found['current_balance'] * (float)$found['percentage_to_return']) / 100.0;
                        $stmtIns = $pdo->prepare("INSERT INTO payouts (investment_id, customer_id, due_date, principal_amount, percentage_value, percentage_amount, paid_amount, status)
                                                  VALUES (?, ?, ?, ?, ?, ?, 0.00, 'pending')");
                        $stmtIns->execute([$targetInvId, $found['customer_id'], $paymentDate, $found['current_balance'], $found['percentage_to_return'], $pctAmt]);
                        $payoutId = (int)$pdo->lastInsertId();
                        $payout = [
                            'id' => $payoutId,
                            'investment_id' => $targetInvId,
                            'customer_id' => $found['customer_id'],
                            'due_date' => $paymentDate,
                            'principal_amount' => $found['current_balance'],
                            'percentage_value' => $found['percentage_to_return'],
                            'percentage_amount' => $pctAmt,
                            'status' => 'pending',
                            'inv_status' => $found['inv_status'],
                            'current_balance' => $found['current_balance'],
                            'investment_date' => $found['investment_date'],
                            'payout_day_offset' => $found['payout_day_offset']
                        ];
                    }
                }
            }

            if (!$payout) {
                jsonResponse(['success' => false, 'message' => 'Payout not found'], 404);
            }

            if ($payout['status'] === 'paid') {
                jsonResponse(['success' => false, 'message' => 'This payout is already marked as paid'], 400);
            }

            // Rule: One monthku one time payout dhan pay pannanum!
            $payMonthStart = date('Y-m-01', strtotime($paymentDate));
            $payMonthEnd = date('Y-m-t', strtotime($paymentDate));
            $stmtPaidCheck = $pdo->prepare("SELECT id, payment_date FROM payouts 
                                            WHERE investment_id = ? 
                                              AND status = 'paid' 
                                              AND payment_date >= ? 
                                              AND payment_date <= ?
                                              AND id != ?");
            $stmtPaidCheck->execute([$payout['investment_id'], $payMonthStart, $payMonthEnd, $payoutId]);
            $alreadyPaid = $stmtPaidCheck->fetch();

            if ($alreadyPaid) {
                jsonResponse([
                    'success' => false,
                    'message' => 'This investor has already received payout for this month (' . date('M Y', strtotime($paymentDate)) . '). Only one payout per month is allowed.'
                ], 400);
            }

            // If paid_amount not specified or 0, default to expected percentage_amount
            if ($paidAmount <= 0) {
                $paidAmount = (float)$payout['percentage_amount'];
            }

            // Update payout record
            $stmtUp = $pdo->prepare("UPDATE payouts
                                     SET status = 'paid',
                                         paid_amount = ?,
                                         payment_date = ?,
                                         payment_mode = ?,
                                         payment_reference = ?,
                                         paid_by_user_id = ?,
                                         notes = ?
                                     WHERE id = ?");
            $stmtUp->execute([$paidAmount, $paymentDate, $paymentMode, $paymentRef, $userId, $notes, $payoutId]);

            // Now check if investment is still active and has active balance > 0
            // If active, automatically schedule the NEXT MONTH'S payout!
            if ($payout['inv_status'] === 'active' && (float)$payout['current_balance'] > 0) {
                // Calculate next month's due date
                $currentDueDt = new DateTime($payout['due_date']);
                $nextMonthDt = new DateTime($currentDueDt->format('Y-m-01'));
                $nextMonthDt->modify('+1 month');
                $year = (int)$nextMonthDt->format('Y');
                $month = (int)$nextMonthDt->format('m');

                // Use the investment date + offset day of month
                $invDt = new DateTime($payout['investment_date']);
                $offset = (int)($payout['payout_day_offset'] ?? 2);
                $anchorDt = (clone $invDt)->modify("+{$offset} days");
                $payoutDay = (int)$anchorDt->format('j');

                $daysInMonth = (int)$nextMonthDt->format('t');
                $finalDay = min($payoutDay, $daysInMonth);
                $nextDueDate = sprintf('%04d-%02d-%02d', $year, $month, $finalDay);

                // Payout is calculated STRICTLY on the current active balance!
                $activeBalance = (float)$payout['current_balance'];
                $percentage = (float)$payout['percentage_to_return'];
                $nextPercentageAmount = ($activeBalance * $percentage) / 100.0;

                // Check if next payout already exists to prevent duplicate
                $stmtCheck = $pdo->prepare("SELECT id FROM payouts WHERE investment_id = ? AND due_date = ?");
                $stmtCheck->execute([$payout['investment_id'], $nextDueDate]);
                if (!$stmtCheck->fetch()) {
                    $stmtNext = $pdo->prepare("INSERT INTO payouts (investment_id, customer_id, due_date, principal_amount, percentage_value, percentage_amount, paid_amount, status, notes)
                                               VALUES (?, ?, ?, ?, ?, ?, 0.00, 'pending', ?)");
                    $stmtNext->execute([
                        $payout['investment_id'],
                        $payout['customer_id'],
                        $nextDueDate,
                        $activeBalance,
                        $percentage,
                        $nextPercentageAmount,
                        'Scheduled monthly payout based on balance ₹' . number_format($activeBalance, 2)
                    ]);
                }
            }

            $pdo->commit();

            jsonResponse([
                'success' => true,
                'message' => 'Payout marked as PAID successfully',
                'payout_id' => $payoutId,
                'paid_amount' => $paidAmount,
                'payment_date' => $paymentDate,
                'payment_mode' => $paymentMode
            ]);

        } catch (Exception $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            jsonResponse(['success' => false, 'message' => 'Error: ' . $e->getMessage()], 500);
        }
    } elseif ($action === 'update') {
        $payoutId = (int)($input['payout_id'] ?? ($input['id'] ?? 0));
        if ($payoutId <= 0) {
            jsonResponse(['success' => false, 'message' => 'Valid Payout ID is required'], 400);
        }

        try {
            $stmt = $pdo->prepare("SELECT * FROM payouts WHERE id = ?");
            $stmt->execute([$payoutId]);
            $existing = $stmt->fetch();
            if (!$existing) {
                jsonResponse(['success' => false, 'message' => 'Payout not found'], 404);
            }

            $dueDate = !empty($input['due_date']) ? $input['due_date'] : $existing['due_date'];
            
            $rawPctAmt = $input['percentage_amount'] ?? $existing['percentage_amount'];
            if (is_string($rawPctAmt)) $rawPctAmt = str_replace([',', ' ', '₹'], '', $rawPctAmt);
            $percentageAmount = (float)$rawPctAmt;

            $rawPaid = $input['paid_amount'] ?? $existing['paid_amount'];
            if (is_string($rawPaid)) $rawPaid = str_replace([',', ' ', '₹'], '', $rawPaid);
            $paidAmount = (float)$rawPaid;

            $status = !empty($input['status']) ? $input['status'] : $existing['status'];
            $paymentDate = !empty($input['payment_date']) ? $input['payment_date'] : $existing['payment_date'];
            $paymentMode = isset($input['payment_mode']) ? trim($input['payment_mode']) : $existing['payment_mode'];
            $paymentRef = isset($input['payment_reference']) ? trim($input['payment_reference']) : ($input['reference_no'] ?? $existing['payment_reference']);
            $notes = isset($input['notes']) ? trim($input['notes']) : $existing['notes'];

            $stmtUp = $pdo->prepare("UPDATE payouts 
                                     SET due_date = ?, percentage_amount = ?, paid_amount = ?, status = ?, payment_date = ?, payment_mode = ?, payment_reference = ?, notes = ? 
                                     WHERE id = ?");
            $stmtUp->execute([$dueDate, $percentageAmount, $paidAmount, $status, $paymentDate, $paymentMode, $paymentRef, $notes, $payoutId]);

            jsonResponse([
                'success' => true,
                'message' => 'Payout updated successfully',
                'payout_id' => $payoutId
            ]);
        } catch (Exception $e) {
            jsonResponse(['success' => false, 'message' => 'Failed to update payout: ' . $e->getMessage()], 500);
        }
    } elseif ($action === 'delete') {
        $payoutId = (int)($input['payout_id'] ?? ($input['id'] ?? ($_GET['id'] ?? 0)));
        if ($payoutId <= 0) {
            jsonResponse(['success' => false, 'message' => 'Valid Payout ID is required'], 400);
        }

        try {
            $stmtDel = $pdo->prepare("DELETE FROM payouts WHERE id = ?");
            $stmtDel->execute([$payoutId]);

            jsonResponse([
                'success' => true,
                'message' => 'Payout deleted successfully'
            ]);
        } catch (Exception $e) {
            jsonResponse(['success' => false, 'message' => 'Failed to delete payout: ' . $e->getMessage()], 500);
        }
    } else {
        jsonResponse(['success' => false, 'message' => 'Unknown action: ' . $action], 400);
    }
} elseif ($method === 'DELETE') {
    $input = getJsonInput();
    $payoutId = (int)($input['payout_id'] ?? ($input['id'] ?? ($_GET['id'] ?? 0)));
    if ($payoutId <= 0) {
        jsonResponse(['success' => false, 'message' => 'Valid Payout ID is required'], 400);
    }

    try {
        $stmtDel = $pdo->prepare("DELETE FROM payouts WHERE id = ?");
        $stmtDel->execute([$payoutId]);

        jsonResponse([
            'success' => true,
            'message' => 'Payout deleted successfully'
        ]);
    } catch (Exception $e) {
        jsonResponse(['success' => false, 'message' => 'Failed to delete payout: ' . $e->getMessage()], 500);
    }
}
} catch (Throwable $e) {
    jsonResponse(['success' => false, 'message' => 'Server error: ' . $e->getMessage()], 500);
}
