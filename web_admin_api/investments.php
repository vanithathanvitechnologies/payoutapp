<?php
session_start();
if (empty($_SESSION['admin_user'])) {
    header('Location: index.php');
    exit();
}

require_once __DIR__ . '/config/db.php';
$pageTitle = 'Investments Management';

$message = '';
$error = '';

// Add Investment
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action']) && $_POST['action'] === 'add_investment') {
    $customerId = (int)($_POST['customer_id'] ?? 0);
    $amount = (float)($_POST['initial_amount'] ?? 0);
    $percentage = (float)($_POST['percentage_to_return'] ?? 0);
    $investDate = !empty($_POST['investment_date']) ? $_POST['investment_date'] : date('Y-m-d');
    $offset = (int)($_POST['payout_day_offset'] ?? 2);
    $notes = trim($_POST['notes'] ?? '');

    if ($customerId > 0 && $amount > 0 && $percentage > 0) {
        try {
            $pdo->beginTransaction();

            $stmtInv = $pdo->prepare("INSERT INTO investments (customer_id, initial_amount, current_balance, percentage_to_return, investment_date, payout_day_offset, status, notes)
                                     VALUES (?, ?, ?, ?, ?, ?, 'active', ?)");
            $stmtInv->execute([$customerId, $amount, $amount, $percentage, $investDate, $offset, $notes]);
            $investmentId = $pdo->lastInsertId();

            // First payout schedule
            $invTime = strtotime($investDate);
            $invDay = (int)date('j', $invTime);
            $payoutDay = $invDay + $offset;

            $year = date('Y', $invTime);
            $month = date('m', $invTime);
            $daysInMonth = cal_days_in_month(CAL_GREGORIAN, (int)$month, (int)$year);
            $finalDay = min($payoutDay, $daysInMonth);
            $dueDate = sprintf('%04d-%02d-%02d', $year, $month, $finalDay);

            $percentageAmount = ($amount * $percentage) / 100.0;

            $stmtPay = $pdo->prepare("INSERT INTO payouts (investment_id, customer_id, due_date, principal_amount, percentage_value, percentage_amount, paid_amount, status, notes)
                                     VALUES (?, ?, ?, ?, ?, ?, 0.00, 'pending', 'First monthly payout')");
            $stmtPay->execute([$investmentId, $customerId, $dueDate, $amount, $percentage, $percentageAmount]);

            $pdo->commit();
            $message = "New investment of ₹" . number_format($amount, 2) . " added successfully!";
        } catch (Exception $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            $error = "Error adding investment: " . $e->getMessage();
        }
    } else {
        $error = "Please fill in all required investment fields.";
    }
}

// Fetch all investments
$sql = "SELECT i.*, c.name AS customer_name, c.mobile_no, c.area
        FROM investments i
        JOIN customers c ON i.customer_id = c.id
        ORDER BY i.id DESC";
$investments = $pdo->query($sql)->fetchAll();

// Fetch all customers for dropdown
$allCustomers = $pdo->query("SELECT id, name, mobile_no, area FROM customers ORDER BY name ASC")->fetchAll();

$preselectCustomer = isset($_GET['customer_id']) ? (int)$_GET['customer_id'] : 0;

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
    <div class="card-header bg-white py-3 d-flex justify-content-between align-items-center">
        <div>
            <h5 class="fw-bold mb-0 text-dark"><i class="fa-solid fa-hand-holding-dollar text-primary me-2"></i> Investments Directory</h5>
            <small class="text-muted">A customer can have multiple investments with separate payout schedules</small>
        </div>
        <div>
            <button type="button" class="btn btn-primary fw-semibold px-3" data-bs-toggle="modal" data-bs-target="#addInvestmentModal">
                <i class="fa-solid fa-plus me-1"></i> Add Investment
            </button>
        </div>
    </div>
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover align-middle mb-0">
                <thead>
                    <tr>
                        <th>Inv #</th>
                        <th>Customer</th>
                        <th>Initial Amount</th>
                        <th>Active Balance</th>
                        <th>Return %</th>
                        <th>Monthly Payout</th>
                        <th>Invest Date</th>
                        <th>Payout Cycle Day</th>
                        <th>Status</th>
                        <th class="text-center">Action</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if (empty($investments)): ?>
                        <tr><td colspan="10" class="text-center py-5 text-muted">No investments found.</td></tr>
                    <?php else: ?>
                        <?php foreach ($investments as $inv): 
                            $monthlyPayout = ($inv['current_balance'] * $inv['percentage_to_return']) / 100.0;
                            $invDay = (int)date('j', strtotime($inv['investment_date']));
                            $payoutDay = $invDay + ($inv['payout_day_offset'] ?? 2);
                        ?>
                            <tr>
                                <td class="fw-bold text-muted">#<?= $inv['id'] ?></td>
                                <td>
                                    <div class="fw-bold text-dark"><?= htmlspecialchars($inv['customer_name']) ?></div>
                                    <small class="text-muted"><i class="fa-solid fa-phone me-1"></i><?= htmlspecialchars($inv['mobile_no']) ?></small>
                                </td>
                                <td class="fw-semibold">₹<?= number_format($inv['initial_amount'], 2) ?></td>
                                <td class="fw-bold text-success">
                                    ₹<?= number_format($inv['current_balance'], 2) ?>
                                    <?php if ($inv['current_balance'] < $inv['initial_amount']): ?>
                                        <div class="text-danger small" style="font-size: 0.75rem;">(Partially returned)</div>
                                    <?php endif; ?>
                                </td>
                                <td><span class="badge bg-secondary-subtle text-secondary fw-semibold"><?= number_format($inv['percentage_to_return'], 2) ?>%</span></td>
                                <td class="fw-bold text-primary">₹<?= number_format($monthlyPayout, 2) ?></td>
                                <td><?= date('d-M-Y', strtotime($inv['investment_date'])) ?></td>
                                <td>
                                    <span class="badge bg-light text-dark border">
                                        <?= $payoutDay ?>th of each month
                                    </span>
                                </td>
                                <td>
                                    <?php if ($inv['status'] === 'active'): ?>
                                        <span class="badge bg-success-subtle text-success">Active</span>
                                    <?php else: ?>
                                        <span class="badge bg-secondary-subtle text-secondary">Closed</span>
                                    <?php endif; ?>
                                </td>
                                <td class="text-center">
                                    <a href="returns.php?investment_id=<?= $inv['id'] ?>&action=new" class="btn btn-outline-danger btn-sm fw-semibold" title="Record Principal Return">
                                        <i class="fa-solid fa-rotate-left me-1"></i> Return Principal
                                    </a>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- Add Investment Modal -->
<div class="modal fade" id="addInvestmentModal" tabindex="-1" aria-labelledby="addInvLabel" aria-hidden="true">
    <div class="modal-dialog">
        <div class="modal-content">
            <form action="investments.php" method="POST">
                <input type="hidden" name="action" value="add_investment">
                <div class="modal-header">
                    <h5 class="modal-title fw-bold" id="addInvLabel"><i class="fa-solid fa-hand-holding-dollar text-primary me-2"></i> Add Investment for Customer</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body">
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Select Investor / Customer <span class="text-danger">*</span></label>
                        <select name="customer_id" class="form-select" required>
                            <option value="">-- Choose Investor --</option>
                            <?php foreach ($allCustomers as $ac): ?>
                                <option value="<?= $ac['id'] ?>" <?= $preselectCustomer === (int)$ac['id'] ? 'selected' : '' ?>>
                                    <?= htmlspecialchars($ac['name']) ?> (<?= htmlspecialchars($ac['mobile_no']) ?> - <?= htmlspecialchars($ac['area']) ?>)
                                </option>
                            <?php endforeach; ?>
                        </select>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Investment Amount (₹) <span class="text-danger">*</span></label>
                        <input type="number" step="0.01" name="initial_amount" class="form-control fw-bold" placeholder="e.g. 500000" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Percentage to Return (%) <span class="text-danger">*</span></label>
                        <input type="number" step="0.01" name="percentage_to_return" class="form-control fw-bold" placeholder="e.g. 2.0" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Investment Date <span class="text-danger">*</span></label>
                        <input type="date" name="investment_date" class="form-control" value="<?= date('Y-m-d') ?>" required>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Payout Offset Days (Default: 2 days after invest date)</label>
                        <input type="number" name="payout_day_offset" class="form-control" value="2" min="0" max="30">
                        <small class="text-muted" style="font-size: 0.75rem;">If customer invests on 10th, payout is due on 12th of month</small>
                    </div>
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Notes</label>
                        <textarea name="notes" class="form-control" rows="2" placeholder="Optional investment notes..."></textarea>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-light" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-primary fw-bold px-4">
                        <i class="fa-solid fa-save me-1"></i> Save Investment
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>

<?php if ((isset($_GET['action']) && $_GET['action'] === 'new') || $preselectCustomer > 0): ?>
<script>
document.addEventListener('DOMContentLoaded', function() {
    var myModal = new bootstrap.Modal(document.getElementById('addInvestmentModal'));
    myModal.show();
});
</script>
<?php endif; ?>

<?php include __DIR__ . '/includes/footer.php'; ?>
