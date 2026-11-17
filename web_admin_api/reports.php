<?php
session_start();
if (empty($_SESSION['admin_user'])) {
    header('Location: index.php');
    exit();
}

require_once __DIR__ . '/config/db.php';
$pageTitle = 'Reports & Audit Logs';

$fromDate = trim($_GET['from_date'] ?? date('Y-m-01'));
$toDate = trim($_GET['to_date'] ?? date('Y-m-t'));
$reportType = trim($_GET['type'] ?? 'payouts'); // payouts or returns

// Export CSV
if (isset($_GET['export']) && $_GET['export'] === 'csv') {
    header('Content-Type: text/csv');
    header('Content-Disposition: attachment; filename="payout_report_' . $fromDate . '_to_' . $toDate . '.csv"');
    $output = fopen('php://output', 'w');

    if ($reportType === 'payouts') {
        fputcsv($output, ['Payout ID', 'Customer Name', 'Mobile', 'Area', 'Principal Amount', 'Return %', 'Percentage Amount', 'Paid Amount', 'Status', 'Due Date', 'Payment Date', 'Payment Mode', 'Reference']);
        $stmt = $pdo->prepare("SELECT p.*, c.name, c.mobile_no, c.area
                               FROM payouts p
                               JOIN customers c ON p.customer_id = c.id
                               WHERE p.due_date BETWEEN ? AND ? OR p.payment_date BETWEEN ? AND ?
                               ORDER BY p.due_date DESC");
        $stmt->execute([$fromDate, $toDate, $fromDate, $toDate]);
        while ($row = $stmt->fetch()) {
            fputcsv($output, [
                $row['id'], $row['name'], $row['mobile_no'], $row['area'],
                $row['principal_amount'], $row['percentage_value'], $row['percentage_amount'],
                $row['paid_amount'], $row['status'], $row['due_date'], $row['payment_date'],
                $row['payment_mode'], $row['payment_reference']
            ]);
        }
    } else {
        fputcsv($output, ['Return ID', 'Customer Name', 'Mobile', 'Area', 'Return Amount', 'Previous Balance', 'New Balance', 'Return Date', 'Payment Mode', 'Reference', 'Notes']);
        $stmt = $pdo->prepare("SELECT r.*, c.name, c.mobile_no, c.area
                               FROM principal_returns r
                               JOIN customers c ON r.customer_id = c.id
                               WHERE r.return_date BETWEEN ? AND ?
                               ORDER BY r.return_date DESC");
        $stmt->execute([$fromDate, $toDate]);
        while ($row = $stmt->fetch()) {
            fputcsv($output, [
                $row['id'], $row['name'], $row['mobile_no'], $row['area'],
                $row['return_amount'], $row['previous_balance'], $row['new_balance'],
                $row['return_date'], $row['payment_mode'], $row['reference_no'], $row['notes']
            ]);
        }
    }
    fclose($output);
    exit();
}

// Fetch report data
if ($reportType === 'payouts') {
    $stmt = $pdo->prepare("SELECT p.*, c.name AS customer_name, c.mobile_no, c.area
                           FROM payouts p
                           JOIN customers c ON p.customer_id = c.id
                           WHERE p.due_date BETWEEN ? AND ? OR p.payment_date BETWEEN ? AND ?
                           ORDER BY p.due_date DESC");
    $stmt->execute([$fromDate, $toDate, $fromDate, $toDate]);
    $reportData = $stmt->fetchAll();
} else {
    $stmt = $pdo->prepare("SELECT r.*, c.name AS customer_name, c.mobile_no, c.area
                           FROM principal_returns r
                           JOIN customers c ON r.customer_id = c.id
                           WHERE r.return_date BETWEEN ? AND ?
                           ORDER BY r.return_date DESC");
    $stmt->execute([$fromDate, $toDate]);
    $reportData = $stmt->fetchAll();
}

include __DIR__ . '/includes/header.php';
?>

<!-- Filter Card -->
<div class="card shadow-sm mb-4">
    <div class="card-body">
        <form method="GET" action="reports.php" class="row g-3 align-items-end">
            <div class="col-md-3">
                <label class="form-label small fw-semibold">Report Category</label>
                <select name="type" class="form-select">
                    <option value="payouts" <?= $reportType === 'payouts' ? 'selected' : '' ?>>Payout Reports</option>
                    <option value="returns" <?= $reportType === 'returns' ? 'selected' : '' ?>>Principal Return Reports</option>
                </select>
            </div>
            <div class="col-md-3">
                <label class="form-label small fw-semibold">From Date</label>
                <input type="date" name="from_date" class="form-control" value="<?= htmlspecialchars($fromDate) ?>">
            </div>
            <div class="col-md-3">
                <label class="form-label small fw-semibold">To Date</label>
                <input type="date" name="to_date" class="form-control" value="<?= htmlspecialchars($toDate) ?>">
            </div>
            <div class="col-md-3 d-flex gap-2">
                <button type="submit" class="btn btn-primary fw-semibold flex-grow-1">
                    <i class="fa-solid fa-filter me-1"></i> Generate
                </button>
                <a href="reports.php?type=<?= $reportType ?>&from_date=<?= $fromDate ?>&to_date=<?= $toDate ?>&export=csv" class="btn btn-outline-success fw-semibold">
                    <i class="fa-solid fa-file-csv me-1"></i> Export
                </a>
            </div>
        </form>
    </div>
</div>

<div class="card shadow-sm mb-4">
    <div class="card-header bg-white py-3">
        <h5 class="fw-bold mb-0 text-dark">
            <i class="fa-solid fa-chart-simple text-primary me-2"></i>
            <?= $reportType === 'payouts' ? 'Payout Reports' : 'Principal Return Reports' ?>
            <span class="text-muted fw-normal fs-6 ms-2">(<?= date('d-M-Y', strtotime($fromDate)) ?> to <?= date('d-M-Y', strtotime($toDate)) ?>)</span>
        </h5>
    </div>
    <div class="card-body p-0">
        <?php if ($reportType === 'payouts'): ?>
            <div class="table-responsive">
                <table class="table table-hover align-middle mb-0">
                    <thead>
                        <tr>
                            <th>Due Date</th>
                            <th>Customer Name</th>
                            <th>Principal Balance</th>
                            <th>Return %</th>
                            <th>Payout Amount</th>
                            <th>Paid Amount</th>
                            <th>Payment Date</th>
                            <th>Payment Mode</th>
                            <th>Status</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($reportData)): ?>
                            <tr><td colspan="9" class="text-center py-5 text-muted">No payout records in selected date range.</td></tr>
                        <?php else: ?>
                            <?php 
                            $totalExpected = 0;
                            $totalPaid = 0;
                            foreach ($reportData as $row): 
                                $totalExpected += (float)$row['percentage_amount'];
                                $totalPaid += (float)$row['paid_amount'];
                            ?>
                                <tr>
                                    <td><?= date('d-M-Y', strtotime($row['due_date'])) ?></td>
                                    <td>
                                        <div class="fw-bold text-dark"><?= htmlspecialchars($row['customer_name']) ?></div>
                                        <small class="text-muted"><?= htmlspecialchars($row['mobile_no']) ?></small>
                                    </td>
                                    <td>₹<?= number_format($row['principal_amount'], 2) ?></td>
                                    <td><?= number_format($row['percentage_value'], 2) ?>%</td>
                                    <td class="fw-bold text-primary">₹<?= number_format($row['percentage_amount'], 2) ?></td>
                                    <td class="fw-bold text-success">₹<?= number_format($row['paid_amount'], 2) ?></td>
                                    <td><?= $row['payment_date'] ? date('d-M-Y', strtotime($row['payment_date'])) : '-' ?></td>
                                    <td><span class="badge bg-light text-dark border"><?= htmlspecialchars($row['payment_mode'] ?? '-') ?></span></td>
                                    <td>
                                        <?php if ($row['status'] === 'paid'): ?>
                                            <span class="badge badge-paid">Paid</span>
                                        <?php else: ?>
                                            <span class="badge badge-pending">Pending</span>
                                        <?php endif; ?>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                            <tr class="table-light fw-bold">
                                <td colspan="4" class="text-end">Total Summary:</td>
                                <td class="text-primary fs-6">₹<?= number_format($totalExpected, 2) ?></td>
                                <td class="text-success fs-6">₹<?= number_format($totalPaid, 2) ?></td>
                                <td colspan="3"></td>
                            </tr>
                        <?php endif; ?>
                    </tbody>
                </table>
            </div>
        <?php else: ?>
            <div class="table-responsive">
                <table class="table table-hover align-middle mb-0">
                    <thead>
                        <tr>
                            <th>Return Date</th>
                            <th>Customer Name</th>
                            <th>Returned Amount</th>
                            <th>Previous Balance</th>
                            <th>New Active Balance</th>
                            <th>Payment Mode</th>
                            <th>Reference / Notes</th>
                        </tr>
                    </thead>
                    <tbody>
                        <?php if (empty($reportData)): ?>
                            <tr><td colspan="7" class="text-center py-5 text-muted">No return records in selected date range.</td></tr>
                        <?php else: ?>
                            <?php 
                            $totalReturned = 0;
                            foreach ($reportData as $row): 
                                $totalReturned += (float)$row['return_amount'];
                            ?>
                                <tr>
                                    <td><?= date('d-M-Y', strtotime($row['return_date'])) ?></td>
                                    <td>
                                        <div class="fw-bold text-dark"><?= htmlspecialchars($row['customer_name']) ?></div>
                                        <small class="text-muted"><?= htmlspecialchars($row['mobile_no']) ?></small>
                                    </td>
                                    <td class="fw-bold text-danger">- ₹<?= number_format($row['return_amount'], 2) ?></td>
                                    <td>₹<?= number_format($row['previous_balance'], 2) ?></td>
                                    <td class="fw-bold text-success">₹<?= number_format($row['new_balance'], 2) ?></td>
                                    <td><span class="badge bg-light text-dark border"><?= htmlspecialchars($row['payment_mode']) ?></span></td>
                                    <td>
                                        <div class="small fw-semibold"><?= htmlspecialchars($row['reference_no'] ?: '-') ?></div>
                                        <small class="text-muted"><?= htmlspecialchars($row['notes'] ?: '') ?></small>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                            <tr class="table-light fw-bold">
                                <td colspan="2" class="text-end">Total Returned:</td>
                                <td class="text-danger fs-6">- ₹<?= number_format($totalReturned, 2) ?></td>
                                <td colspan="4"></td>
                            </tr>
                        <?php endif; ?>
                    </tbody>
                </table>
            </div>
        <?php endif; ?>
    </div>
</div>

<?php include __DIR__ . '/includes/footer.php'; ?>
