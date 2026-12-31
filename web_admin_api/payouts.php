<?php
session_start();
if (empty($_SESSION['admin_user'])) {
    header('Location: index.php');
    exit();
}

require_once __DIR__ . '/config/db.php';
$pageTitle = 'Payout Section';

$message = '';
$error = '';

// Handle Mark Paid action
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action']) && $_POST['action'] === 'mark_paid') {
    $payoutId = (int)($_POST['payout_id'] ?? 0);
    $paymentDate = !empty($_POST['payment_date']) ? $_POST['payment_date'] : date('Y-m-d');
    $paymentMode = trim($_POST['payment_mode'] ?? 'Cash');
    $paidAmount = (float)($_POST['paid_amount'] ?? 0);
    $reference = trim($_POST['payment_reference'] ?? '');
    $notes = trim($_POST['notes'] ?? '');
    $userId = (int)($_SESSION['admin_user']['id'] ?? 1);

    if ($payoutId > 0 && $paidAmount > 0) {
        try {
            $pdo->beginTransaction();

            $stmt = $pdo->prepare("SELECT p.*, i.current_balance, i.percentage_to_return, i.investment_date, i.payout_day_offset, i.status AS inv_status
                                   FROM payouts p
                                   JOIN investments i ON p.investment_id = i.id
                                   WHERE p.id = ?");
            $stmt->execute([$payoutId]);
            $payout = $stmt->fetch();

            if (!$payout) {
                throw new Exception("Payout record not found.");
            }

            if ($payout['status'] === 'paid') {
                throw new Exception("This payout is already marked as paid.");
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
            if ($stmtPaidCheck->fetch()) {
                throw new Exception("This investor has already received payout for this month (" . date('M Y', strtotime($paymentDate)) . "). Only one payout per month is allowed.");
            }

            // Update this payout to paid
            $stmtUp = $pdo->prepare("UPDATE payouts
                                     SET status = 'paid',
                                         paid_amount = ?,
                                         payment_date = ?,
                                         payment_mode = ?,
                                         payment_reference = ?,
                                         paid_by_user_id = ?,
                                         notes = ?
                                     WHERE id = ?");
            $stmtUp->execute([$paidAmount, $paymentDate, $paymentMode, $reference, $userId, $notes, $payoutId]);

            // Auto-schedule the next month's payout if the investment is active
            if ($payout['inv_status'] === 'active' && (float)$payout['current_balance'] > 0) {
                $currentDue = strtotime($payout['due_date']);
                $nextMonthTime = strtotime('+1 month', $currentDue);
                $year = date('Y', $nextMonthTime);
                $month = date('m', $nextMonthTime);

                $invDay = (int)date('j', strtotime($payout['investment_date']));
                $offset = (int)($payout['payout_day_offset'] ?? 2);
                $payoutDay = $invDay + $offset;

                $daysInMonth = cal_days_in_month(CAL_GREGORIAN, (int)$month, (int)$year);
                $finalDay = min($payoutDay, $daysInMonth);
                $nextDueDate = sprintf('%04d-%02d-%02d', $year, $month, $finalDay);

                $activeBalance = (float)$payout['current_balance'];
                $percentage = (float)$payout['percentage_to_return'];
                $nextPercentageAmount = ($activeBalance * $percentage) / 100.0;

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
                        'Monthly payout scheduled on balance ₹' . number_format($activeBalance, 2)
                    ]);
                }
            }

            $pdo->commit();
            $message = "Payout of ₹" . number_format($paidAmount, 2) . " marked as PAID successfully! Next month's payout scheduled.";
        } catch (Exception $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            $error = "Error updating payout: " . $e->getMessage();
        }
    } else {
        $error = "Please provide valid payout ID and paid amount.";
    }
}

// Fetch Pending and Paid Payouts
$customerIdFilter = isset($_GET['customer_id']) ? (int)$_GET['customer_id'] : 0;
$startOfMonth = date('Y-m-01');
$endOfMonth = date('Y-m-t');

// Rule: Pending list shows only current month's due for active investments;
// once paid for current month, do NOT appear in pending list!
// Future month scheduled payouts don't appear in pending until that month starts.
$sqlPending = "SELECT p.*, c.name AS customer_name, c.mobile_no, c.area, i.current_balance, i.percentage_to_return, i.investment_date, i.payout_day_offset
               FROM payouts p
               JOIN customers c ON p.customer_id = c.id
               JOIN investments i ON p.investment_id = i.id
               WHERE p.status = 'pending'
                 AND i.status = 'active'
                 AND i.current_balance > 0
                 AND p.due_date >= '{$startOfMonth}'
                 AND p.due_date <= '{$endOfMonth}'
                 AND p.investment_id NOT IN (
                     SELECT investment_id FROM payouts 
                     WHERE status = 'paid' 
                       AND due_date >= '{$startOfMonth}' 
                       AND due_date <= '{$endOfMonth}'
                 )";
if ($customerIdFilter > 0) {
    $sqlPending .= " AND p.customer_id = {$customerIdFilter}";
}
$sqlPending .= " ORDER BY p.due_date ASC";
$pendingPayouts = $pdo->query($sqlPending)->fetchAll();

$sqlPaid = "SELECT p.*, c.name AS customer_name, c.mobile_no, c.area, i.current_balance, u.full_name AS paid_by_name
            FROM payouts p
            JOIN customers c ON p.customer_id = c.id
            JOIN investments i ON p.investment_id = i.id
            LEFT JOIN users u ON p.paid_by_user_id = u.id
            WHERE p.status = 'paid'";
if ($customerIdFilter > 0) {
    $sqlPaid .= " AND p.customer_id = {$customerIdFilter}";
}
$sqlPaid .= " ORDER BY p.payment_date DESC, p.id DESC";
$paidPayouts = $pdo->query($sqlPaid)->fetchAll();

include __DIR__ . '/includes/header.php';
?>

<?php if ($message): ?>
    <div class="alert alert-success alert-dismissible fade show" role="alert">
        <i class="fa-solid fa-circle-check me-2"></i> <?= $message ?>
        <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
    </div>
<?php endif; ?>

<?php if ($error): ?>
    <div class="alert alert-danger alert-dismissible fade show" role="alert">
        <i class="fa-solid fa-triangle-exclamation me-2"></i> <?= $error ?>
        <button type="button" class="btn-close" data-bs-dismiss="alert" aria-label="Close"></button>
    </div>
<?php endif; ?>

<div class="card shadow-sm mb-4">
    <div class="card-header bg-white pt-3 pb-0 border-bottom-0">
        <div class="d-flex justify-content-between align-items-center mb-2">
            <div>
                <h5 class="fw-bold mb-0 text-dark"><i class="fa-solid fa-money-bill-transfer text-primary me-2"></i> Payout Management</h5>
                <small class="text-muted">Manage scheduled returns, process payments & maintain payment audit</small>
            </div>
            <div class="badge bg-light text-dark border p-2">
                <i class="fa-solid fa-circle-info text-primary me-1"></i>
                <strong>Schedule Rule:</strong> Invested on 10th &rarr; Payout scheduled 2 days after (12th of month)
            </div>
        </div>

        <ul class="nav nav-tabs card-header-tabs" id="payoutSectionTabs" role="tablist">
            <li class="nav-item" role="presentation">
                <button class="nav-link active fw-bold text-warning-emphasis" id="pending-tab" data-bs-toggle="tab" data-bs-target="#pending-tab-pane" type="button" role="tab">
                    <i class="fa-solid fa-hourglass-half me-1"></i> Pending Payout List
                    <span class="badge bg-warning text-dark ms-1"><?= count($pendingPayouts) ?></span>
                </button>
            </li>
            <li class="nav-item" role="presentation">
                <button class="nav-link fw-bold text-success-emphasis" id="paid-tab" data-bs-toggle="tab" data-bs-target="#paid-tab-pane" type="button" role="tab">
                    <i class="fa-solid fa-circle-check me-1"></i> Paid Payout List
                    <span class="badge bg-success ms-1"><?= count($paidPayouts) ?></span>
                </button>
            </li>
        </ul>
    </div>
    <div class="card-body p-0">
        <div class="tab-content" id="payoutSectionContent">
            
            <!-- PENDING PAYOUTS -->
            <div class="tab-pane fade show active" id="pending-tab-pane" role="tabpanel">
                <div class="table-responsive">
                    <table class="table table-hover align-middle mb-0">
                        <thead>
                            <tr>
                                <th>Customer Name</th>
                                <th>Investment Amount</th>
                                <th>Percentage Value</th>
                                <th>Percentage Amount</th>
                                <th>Paid Amount</th>
                                <th>Due Date</th>
                                <th class="text-center">Action</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (empty($pendingPayouts)): ?>
                                <tr><td colspan="7" class="text-center py-5 text-muted">No pending payouts. All up to date!</td></tr>
                            <?php else: ?>
                                <?php foreach ($pendingPayouts as $p): ?>
                                    <tr>
                                        <td>
                                            <div class="fw-bold text-dark fs-6"><?= htmlspecialchars($p['customer_name']) ?></div>
                                            <small class="text-muted"><i class="fa-solid fa-phone me-1"></i><?= htmlspecialchars($p['mobile_no']) ?> &bull; <?= htmlspecialchars($p['area']) ?></small>
                                        </td>
                                        <td class="fw-semibold">₹<?= number_format($p['principal_amount'], 2) ?></td>
                                        <td><span class="badge bg-secondary-subtle text-secondary fw-semibold"><?= number_format($p['percentage_value'], 2) ?>%</span></td>
                                        <td class="fw-bold text-primary fs-6">₹<?= number_format($p['percentage_amount'], 2) ?></td>
                                        <td class="text-muted">₹<?= number_format($p['paid_amount'], 2) ?></td>
                                        <td>
                                            <span class="badge bg-light text-dark border">
                                                <i class="fa-regular fa-calendar me-1"></i><?= date('d-M-Y', strtotime($p['due_date'])) ?>
                                            </span>
                                        </td>
                                        <td class="text-center">
                                            <button type="button" class="btn btn-success btn-sm px-3 fw-bold btn-paid"
                                                data-bs-toggle="modal"
                                                data-bs-target="#payModal"
                                                data-id="<?= $p['id'] ?>"
                                                data-customer="<?= htmlspecialchars($p['customer_name']) ?>"
                                                data-amount="<?= $p['percentage_amount'] ?>"
                                                data-date="<?= $p['due_date'] ?>">
                                                <i class="fa-solid fa-check me-1"></i> Paid
                                            </button>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            <?php endif; ?>
                        </tbody>
                    </table>
                </div>
            </div>

            <!-- PAID PAYOUTS -->
            <div class="tab-pane fade" id="paid-tab-pane" role="tabpanel">
                <div class="table-responsive">
                    <table class="table table-hover align-middle mb-0">
                        <thead>
                            <tr>
                                <th>Customer Name</th>
                                <th>Investment Amount</th>
                                <th>Percentage Value</th>
                                <th>Percentage Amount</th>
                                <th>Paid Amount</th>
                                <th>Payment Date</th>
                                <th>Payment Mode</th>
                                <th>Reference / Notes</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (empty($paidPayouts)): ?>
                                <tr><td colspan="8" class="text-center py-5 text-muted">No paid payouts recorded yet.</td></tr>
                            <?php else: ?>
                                <?php foreach ($paidPayouts as $p): ?>
                                    <tr>
                                        <td>
                                            <div class="fw-bold text-dark"><?= htmlspecialchars($p['customer_name']) ?></div>
                                            <small class="text-muted"><?= htmlspecialchars($p['mobile_no']) ?></small>
                                        </td>
                                        <td class="fw-semibold">₹<?= number_format($p['principal_amount'], 2) ?></td>
                                        <td><span class="badge bg-light text-secondary"><?= number_format($p['percentage_value'], 2) ?>%</span></td>
                                        <td>₹<?= number_format($p['percentage_amount'], 2) ?></td>
                                        <td class="fw-bold text-success">₹<?= number_format($p['paid_amount'], 2) ?></td>
                                        <td>
                                            <span class="badge bg-success-subtle text-success">
                                                <i class="fa-solid fa-calendar-check me-1"></i><?= date('d-M-Y', strtotime($p['payment_date'])) ?>
                                            </span>
                                        </td>
                                        <td><span class="badge bg-light text-dark border"><?= htmlspecialchars($p['payment_mode'] ?? 'Cash') ?></span></td>
                                        <td>
                                            <div class="small fw-semibold"><?= htmlspecialchars($p['payment_reference'] ?? '-') ?></div>
                                            <small class="text-muted"><?= htmlspecialchars($p['notes'] ?? '') ?></small>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            <?php endif; ?>
                        </tbody>
                    </table>
                </div>
            </div>

        </div>
    </div>
</div>

<!-- Modal for Paid Click -->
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
                        <label class="form-label small fw-semibold">Payment Date <span class="text-danger">*</span></label>
                        <input type="date" name="payment_date" class="form-control" value="<?= date('Y-m-d') ?>" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Payment Mode <span class="text-danger">*</span></label>
                        <select name="payment_mode" class="form-select" required>
                            <option value="Cash">Cash</option>
                            <option value="UPI / GPay / PhonePe">UPI / GPay / PhonePe</option>
                            <option value="Bank Transfer (NEFT/IMPS)">Bank Transfer (NEFT/IMPS)</option>
                            <option value="Cheque">Cheque</option>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Paid Amount (₹) <span class="text-danger">*</span></label>
                        <input type="number" step="0.01" name="paid_amount" id="modalPaidAmount" class="form-control fw-bold fs-5" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Transaction / Cheque / UTR Reference (Optional)</label>
                        <input type="text" name="payment_reference" class="form-control" placeholder="e.g. UTR293847291">
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Notes</label>
                        <textarea name="notes" class="form-control" rows="2" placeholder="Monthly payout paid"></textarea>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-light" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-success fw-bold px-4">
                        <i class="fa-solid fa-check me-1"></i> Save Payment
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
