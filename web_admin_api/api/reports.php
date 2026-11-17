<?php
require_once __DIR__ . '/../config/db.php';

header('Content-Type: application/json; charset=utf-8');

$fromDate = trim($_GET['from_date'] ?? date('Y-m-01'));
$toDate = trim($_GET['to_date'] ?? date('Y-m-t'));
$customerId = isset($_GET['customer_id']) ? (int)$_GET['customer_id'] : 0;
// Optional: 'investor' | 'investment' (empty = both)
$capitalType = normalizeCapitalType($_GET['capital_type'] ?? ($_GET['type'] ?? ''));
$userId = isset($_GET['user_id']) ? (int)$_GET['user_id'] : 0;

try {
    // Helper to run a scalar KPI query with optional capital type + user filter
    $kpi = function ($sql, $joinCustomerCol) use ($pdo, $capitalType, $userId) {
        $params = [];
        $conditions = [];
        if ($userId > 0) {
            $conditions[] = "{$joinCustomerCol} IN (SELECT id FROM customers WHERE created_by_user_id = ?)";
            $params[] = $userId;
        }
        if (!empty($capitalType)) {
            $conditions[] = "{$joinCustomerCol} IN (SELECT id FROM customers WHERE capital_type = ?)";
            $params[] = $capitalType;
        }
        if (!empty($conditions)) {
            $keyword = (stripos($sql, ' WHERE ') !== false) ? ' AND ' : ' WHERE ';
            $sql .= $keyword . implode(' AND ', $conditions);
        }
        $stmt = $pdo->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchColumn();
    };

    // 1. KPI Statistics
    $totalCustomers = (int)$kpi("SELECT COUNT(*) FROM customers", 'id');
    $totalInvested = (float)$kpi("SELECT COALESCE(SUM(initial_amount), 0) FROM investments", 'customer_id');
    $activeCapital = (float)$kpi("SELECT COALESCE(SUM(current_balance), 0) FROM investments WHERE status = 'active'", 'customer_id');
    $totalPrincipalReturned = (float)$kpi("SELECT COALESCE(SUM(return_amount), 0) FROM principal_returns", 'customer_id');
    $totalPayoutsPaid = (float)$kpi("SELECT COALESCE(SUM(paid_amount), 0) FROM payouts WHERE status = 'paid'", 'customer_id');
    $totalPayoutsPending = (float)$kpi("SELECT COALESCE(SUM(percentage_amount), 0) FROM payouts WHERE status = 'pending'", 'customer_id');

    // 2. Payouts in Date Range
    $sqlPayouts = "SELECT p.*, c.name AS customer_name, c.mobile_no, c.area, c.capital_type, i.percentage_to_return
                   FROM payouts p
                   JOIN customers c ON p.customer_id = c.id
                   JOIN investments i ON p.investment_id = i.id
                   WHERE (p.due_date BETWEEN ? AND ? OR p.payment_date BETWEEN ? AND ?)";
    $paramsPay = [$fromDate, $toDate, $fromDate, $toDate];
    if ($userId > 0) {
        $sqlPayouts .= " AND c.created_by_user_id = ?";
        $paramsPay[] = $userId;
    }
    if ($customerId > 0) {
        $sqlPayouts .= " AND p.customer_id = ?";
        $paramsPay[] = $customerId;
    }
    if (!empty($capitalType)) {
        $sqlPayouts .= " AND c.capital_type = ?";
        $paramsPay[] = $capitalType;
    }
    $sqlPayouts .= " ORDER BY p.due_date DESC";
    $stmtPay = $pdo->prepare($sqlPayouts);
    $stmtPay->execute($paramsPay);
    $payoutReport = $stmtPay->fetchAll();

    // 3. Principal Returns in Date Range
    $sqlReturns = "SELECT r.*, c.name AS customer_name, c.mobile_no, c.area, c.capital_type
                   FROM principal_returns r
                   JOIN customers c ON r.customer_id = c.id
                   WHERE r.return_date BETWEEN ? AND ?";
    $paramsRet = [$fromDate, $toDate];
    if ($userId > 0) {
        $sqlReturns .= " AND c.created_by_user_id = ?";
        $paramsRet[] = $userId;
    }
    if ($customerId > 0) {
        $sqlReturns .= " AND r.customer_id = ?";
        $paramsRet[] = $customerId;
    }
    if (!empty($capitalType)) {
        $sqlReturns .= " AND c.capital_type = ?";
        $paramsRet[] = $capitalType;
    }
    $sqlReturns .= " ORDER BY r.return_date DESC";
    $stmtRet = $pdo->prepare($sqlReturns);
    $stmtRet->execute($paramsRet);
    $returnReport = $stmtRet->fetchAll();

    jsonResponse([
        'success' => true,
        'capital_type' => $capitalType ?: 'all',
        'date_range' => [
            'from_date' => $fromDate,
            'to_date' => $toDate
        ],
        'kpis' => [
            'total_investors' => $totalCustomers,
            'total_invested' => $totalInvested,
            'active_capital' => $activeCapital,
            'total_principal_returned' => $totalPrincipalReturned,
            'total_payouts_paid' => $totalPayoutsPaid,
            'total_payouts_pending' => $totalPayoutsPending
        ],
        'payouts' => $payoutReport,
        'returns' => $returnReport
    ]);

} catch (Exception $e) {
    jsonResponse(['success' => false, 'message' => 'Error: ' . $e->getMessage()], 500);
}
