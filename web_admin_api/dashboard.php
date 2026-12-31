<?php
session_start();
if (empty($_SESSION['admin_user'])) {
    header('Location: index.php');
    exit();
}

require_once __DIR__ . '/config/db.php';
$pageTitle = 'Dashboard';

// Fetch Metrics
$totalInvestors = (int)$pdo->query("SELECT COUNT(*) FROM customers")->fetchColumn();
$totalInvested = (float)$pdo->query("SELECT COALESCE(SUM(initial_amount), 0) FROM investments")->fetchColumn();
$activeCapital = (float)$pdo->query("SELECT COALESCE(SUM(current_balance), 0) FROM investments WHERE status = 'active'")->fetchColumn();
$startMonth = date('Y-m-01');
$endMonth = date('Y-m-t');

// Rule: Pending list/counts include only current month's due for active investments!
$totalPendingPayouts = (float)$pdo->query("
    SELECT COALESCE(SUM(p.percentage_amount), 0) 
    FROM payouts p
    JOIN investments i ON p.investment_id = i.id
    WHERE p.status = 'pending' 
      AND i.status = 'active'
      AND i.current_balance > 0
      AND p.due_date >= '{$startMonth}'
      AND p.due_date <= '{$endMonth}'
      AND p.investment_id NOT IN (
          SELECT investment_id FROM payouts 
          WHERE status = 'paid' 
            AND due_date >= '{$startMonth}' 
            AND due_date <= '{$endMonth}'
      )
")->fetchColumn();

$pendingPayoutCount = (int)$pdo->query("
    SELECT COUNT(*) 
    FROM payouts p
    JOIN investments i ON p.investment_id = i.id
    WHERE p.status = 'pending' 
      AND i.status = 'active'
      AND i.current_balance > 0
      AND p.due_date >= '{$startMonth}'
      AND p.due_date <= '{$endMonth}'
      AND p.investment_id NOT IN (
          SELECT investment_id FROM payouts 
          WHERE status = 'paid' 
            AND due_date >= '{$startMonth}' 
            AND due_date <= '{$endMonth}'
      )
")->fetchColumn();

$totalReturns = (float)$pdo->query("SELECT COALESCE(SUM(return_amount), 0) FROM principal_returns")->fetchColumn();

// Payout lists for Today, Next Week, This Month
$today = date('Y-m-d');
$next7Days = date('Y-m-d', strtotime('+7 days'));

// Helper: get pending payouts in date range, one per investment (latest due_date per investment),
// excluding investments already paid this month
function getPayoutsList($pdo, $startDate, $endDate) {
    global $startMonth, $endMonth;
    // Investments paid this month
    $stmt = $pdo->prepare("SELECT DISTINCT investment_id FROM payouts 
                           WHERE status = 'paid' 
                             AND payment_date >= ? AND payment_date <= ?");
    $stmt->execute([$startMonth, $endMonth]);
    $paidInvIds = array_column($stmt->fetchAll(), 'investment_id');

    $excludeClause = '';
    if (!empty($paidInvIds)) {
        $placeholders = implode(',', array_fill(0, count($paidInvIds), '?'));
        $excludeClause = " AND p.investment_id NOT IN ({$placeholders})";
    }

    $sql = "SELECT p.*, c.name AS customer_name, c.mobile_no, c.area, 
                   i.current_balance, i.percentage_to_return, i.investment_date
            FROM payouts p
            JOIN customers c ON p.customer_id = c.id
            JOIN investments i ON p.investment_id = i.id
            WHERE p.due_date BETWEEN ? AND ?
              AND p.status = 'pending'
              {$excludeClause}
            ORDER BY p.due_date ASC, p.id DESC";

    $params = [$startDate, $endDate, ...$paidInvIds];
    $stmt2 = $pdo->prepare($sql);
    $stmt2->execute($params);
    $rows = $stmt2->fetchAll();

    // One card per investment: keep latest due_date per investment_id
    $seen = [];
    $result = [];
    foreach ($rows as $row) {
        $invId = $row['investment_id'];
        if (!isset($seen[$invId])) {
            $seen[$invId] = true;
            $result[] = $row;
        }
    }
    return $result;
}

$todayPayouts = getPayoutsList($pdo, $today, $today);
$nextWeekPayouts = getPayoutsList($pdo, $today, $next7Days);
$monthPayouts = getPayoutsList($pdo, $startMonth, $endMonth);

include __DIR__ . '/includes/header.php';
?>

<!-- KPI Cards -->
<div class="row g-3 mb-4">
    <!-- Total No of Investors (CLICKABLE to Investors page) -->
    <div class="col-md-3">
        <a href="investors.php" class="text-decoration-none">
            <div class="card stat-card border-start border-primary border-4 shadow-sm hover-shadow transition">
                <div>
                    <div class="text-muted small fw-semibold text-uppercase">Total No of Investors</div>
                    <h3 class="fw-bold my-1 text-dark"><?= number_format($totalInvestors) ?></h3>
                    <small class="text-primary fw-semibold"><i class="fa-solid fa-arrow-up-right-from-square"></i> Click to view list & add</small>
                </div>
                <div class="stat-icon bg-primary-subtle text-primary">
                    <i class="fa-solid fa-users"></i>
                </div>
            </div>
        </a>
    </div>

    <!-- Active Capital Balance -->
    <div class="col-md-3">
        <div class="card stat-card border-start border-success border-4 shadow-sm">
            <div>
                <div class="text-muted small fw-semibold text-uppercase">Active Principal</div>
                <h3 class="fw-bold my-1 text-dark">₹<?= number_format($activeCapital, 2) ?></h3>
                <small class="text-muted">Total Invested: ₹<?= number_format($totalInvested, 2) ?></small>
            </div>
            <div class="stat-icon bg-success-subtle text-success">
                <i class="fa-solid fa-vault"></i>
            </div>
        </div>
    </div>

    <!-- Pending Payouts -->
    <div class="col-md-3">
        <div class="card stat-card border-start border-warning border-4 shadow-sm">
            <div>
                <div class="text-muted small fw-semibold text-uppercase">Pending Payouts</div>
                <h3 class="fw-bold my-1 text-dark">₹<?= number_format($totalPendingPayouts, 2) ?></h3>
                <small class="text-warning fw-semibold"><?= $pendingPayoutCount ?> payouts due</small>
            </div>
            <div class="stat-icon bg-warning-subtle text-warning">
                <i class="fa-solid fa-clock-rotate-left"></i>
            </div>
        </div>
    </div>

    <!-- Total Principal Returned -->
    <div class="col-md-3">
        <div class="card stat-card border-start border-info border-4 shadow-sm">
            <div>
                <div class="text-muted small fw-semibold text-uppercase">Principal Returned</div>
                <h3 class="fw-bold my-1 text-dark">₹<?= number_format($totalReturns, 2) ?></h3>
                <small class="text-muted"><a href="returns.php" class="text-decoration-none">View Returns <i class="fa-solid fa-chevron-right"></i></a></small>
            </div>
            <div class="stat-icon bg-info-subtle text-info">
                <i class="fa-solid fa-rotate-left"></i>
            </div>
        </div>
    </div>
</div>

<!-- Quick Actions & Payout Schedules -->
<div class="d-flex justify-content-between align-items-center mb-3">
    <h5 class="fw-bold mb-0"><i class="fa-solid fa-calendar-days text-primary me-2"></i> Payout Schedule Lists</h5>
    <div class="d-flex gap-2">
        <a href="investors.php?action=new" class="btn btn-primary btn-sm px-3 fw-semibold">
            <i class="fa-solid fa-user-plus me-1"></i> Add Investor
        </a>
        <a href="investments.php?action=new" class="btn btn-outline-primary btn-sm px-3 fw-semibold">
            <i class="fa-solid fa-plus me-1"></i> Add Investment
        </a>
        <a href="returns.php?action=new" class="btn btn-outline-secondary btn-sm px-3 fw-semibold">
            <i class="fa-solid fa-rotate-left me-1"></i> Record Return
        </a>
    </div>
</div>

<div class="card shadow-sm mb-4">
    <div class="card-header bg-white border-bottom-0 pt-3">
        <ul class="nav nav-tabs card-header-tabs" id="payoutTabs" role="tablist">
            <li class="nav-item" role="presentation">
                <button class="nav-link active fw-semibold" id="today-tab" data-bs-toggle="tab" data-bs-target="#today-tab-pane" type="button" role="tab">
                    <i class="fa-solid fa-bell text-danger me-1"></i> Today's Payouts
                    <span class="badge bg-danger ms-1"><?= count($todayPayouts) ?></span>
                </button>
            </li>
            <li class="nav-item" role="presentation">
                <button class="nav-link fw-semibold" id="next-week-tab" data-bs-toggle="tab" data-bs-target="#next-week-pane" type="button" role="tab">
                    <i class="fa-solid fa-calendar-week text-primary me-1"></i> Next Week Payouts
                    <span class="badge bg-primary ms-1"><?= count($nextWeekPayouts) ?></span>
                </button>
            </li>
            <li class="nav-item" role="presentation">
                <button class="nav-link fw-semibold" id="this-month-tab" data-bs-toggle="tab" data-bs-target="#this-month-pane" type="button" role="tab">
                    <i class="fa-solid fa-calendar-days text-success me-1"></i> This Month Payouts
                    <span class="badge bg-success ms-1"><?= count($monthPayouts) ?></span>
                </button>
            </li>
        </ul>
    </div>
    <div class="card-body p-0">
        <div class="tab-content" id="payoutTabContent">
            <!-- TODAY'S PAYOUTS -->
            <div class="tab-pane fade show active" id="today-tab-pane" role="tabpanel">
                <?php renderPayoutTable($todayPayouts, 'Today ('.date('d-M-Y').')'); ?>
            </div>

            <!-- NEXT WEEK PAYOUTS -->
            <div class="tab-pane fade" id="next-week-pane" role="tabpanel">
                <?php renderPayoutTable($nextWeekPayouts, 'Next 7 Days'); ?>
            </div>

            <!-- THIS MONTH PAYOUTS -->
            <div class="tab-pane fade" id="this-month-pane" role="tabpanel">
                <?php renderPayoutTable($monthPayouts, date('F Y')); ?>
            </div>
        </div>
    </div>
</div>

<?php
function renderPayoutTable($list, $label) {
    if (empty($list)) {
        echo '<div class="text-center py-5 text-muted"><i class="fa-regular fa-calendar-check fa-3x mb-3 text-secondary"></i><p class="mb-0">No payouts scheduled for ' . htmlspecialchars($label) . '</p></div>';
        return;
    }
?>
    <div class="table-responsive">
        <table class="table table-hover align-middle mb-0">
            <thead>
                <tr>
                    <th>Customer Name</th>
                    <th>Mobile & Area</th>
                    <th>Investment Principal</th>
                    <th>Return %</th>
                    <th>Payout Amount</th>
                    <th>Due Date</th>
                    <th>Status</th>
                    <th class="text-center">Action</th>
                </tr>
            </thead>
            <tbody>
                <?php foreach ($list as $item): ?>
                    <tr>
                        <td class="fw-bold text-dark">
                            <i class="fa-solid fa-circle-user text-primary me-2"></i>
                            <?= htmlspecialchars($item['customer_name']) ?>
                        </td>
                        <td>
                            <div class="small fw-semibold"><?= htmlspecialchars($item['mobile_no']) ?></div>
                            <small class="text-muted"><i class="fa-solid fa-location-dot me-1"></i><?= htmlspecialchars($item['area']) ?></small>
                        </td>
                        <td class="fw-semibold">₹<?= number_format($item['principal_amount'], 2) ?></td>
                        <td><span class="badge bg-secondary-subtle text-secondary fw-semibold"><?= number_format($item['percentage_value'], 2) ?>%</span></td>
                        <td class="fw-bold text-primary">₹<?= number_format($item['percentage_amount'], 2) ?></td>
                        <td>
                            <span class="badge bg-light text-dark border">
                                <i class="fa-regular fa-calendar me-1"></i><?= date('d-M-Y', strtotime($item['due_date'])) ?>
                            </span>
                        </td>
                        <td>
                            <?php if ($item['status'] === 'paid'): ?>
                                <span class="badge badge-paid px-2 py-1"><i class="fa-solid fa-check me-1"></i> Paid (₹<?= number_format($item['paid_amount'], 2) ?>)</span>
                            <?php else: ?>
                                <span class="badge badge-pending px-2 py-1"><i class="fa-solid fa-hourglass-half me-1"></i> Pending</span>
                            <?php endif; ?>
                        </td>
                        <td class="text-center">
                            <?php if ($item['status'] === 'pending'): ?>
                                <button type="button" class="btn btn-success btn-sm px-3 fw-bold btn-paid"
                                    data-bs-toggle="modal"
                                    data-bs-target="#payModal"
                                    data-id="<?= $item['id'] ?>"
                                    data-customer="<?= htmlspecialchars($item['customer_name']) ?>"
                                    data-amount="<?= $item['percentage_amount'] ?>"
                                    data-date="<?= $item['due_date'] ?>">
                                    <i class="fa-solid fa-check me-1"></i> Paid
                                </button>
                            <?php else: ?>
                                <span class="text-success small fw-semibold"><i class="fa-solid fa-check-double"></i> Completed</span>
                            <?php endif; ?>
                        </td>
                    </tr>
                <?php endforeach; ?>
            </tbody>
        </table>
    </div>
<?php } ?>

<!-- Mark as Paid Modal -->
<div class="modal fade" id="payModal" tabindex="-1" aria-labelledby="payModalLabel" aria-hidden="true">
    <div class="modal-dialog">
        <div class="modal-content">
            <form action="payouts.php" method="POST">
                <input type="hidden" name="action" value="mark_paid">
                <input type="hidden" name="payout_id" id="modalPayoutId">
                <div class="modal-header">
                    <h5 class="modal-title fw-bold" id="payModalLabel"><i class="fa-solid fa-money-check-dollar text-success me-2"></i> Record Payout Payment</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body">
                    <div class="alert alert-info py-2 small mb-3">
                        Paying to: <strong id="modalCustomerName"></strong> | Due Payout: <strong id="modalAmount"></strong>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Payment Date</label>
                        <input type="date" name="payment_date" class="form-control" value="<?= date('Y-m-d') ?>" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Payment Mode</label>
                        <select name="payment_mode" class="form-select" required>
                            <option value="Cash">Cash</option>
                            <option value="UPI / GPay / PhonePe">UPI / GPay / PhonePe</option>
                            <option value="Bank Transfer (NEFT/IMPS)">Bank Transfer (NEFT/IMPS)</option>
                            <option value="Cheque">Cheque</option>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Paid Amount (₹)</label>
                        <input type="number" step="0.01" name="paid_amount" id="modalPaidAmount" class="form-control fw-bold" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Payment Reference / Transaction ID (Optional)</label>
                        <input type="text" name="payment_reference" class="form-control" placeholder="e.g. UPI Ref / Cheque No">
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Notes</label>
                        <textarea name="notes" class="form-control" rows="2" placeholder="Monthly payout paid"></textarea>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-light" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-success fw-bold px-4">
                        <i class="fa-solid fa-check me-1"></i> Confirm & Save
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>

<script>
document.addEventListener('DOMContentLoaded', function() {
    const payButtons = document.querySelectorAll('.btn-paid');
    payButtons.forEach(btn => {
        btn.addEventListener('click', function() {
            document.getElementById('modalPayoutId').value = this.dataset.id;
            document.getElementById('modalCustomerName').textContent = this.dataset.customer;
            document.getElementById('modalAmount').textContent = '₹' + parseFloat(this.dataset.amount).toLocaleString('en-IN', {minimumFractionDigits: 2});
            document.getElementById('modalPaidAmount').value = this.dataset.amount;
        });
    });
});
</script>

<?php include __DIR__ . '/includes/footer.php'; ?>
