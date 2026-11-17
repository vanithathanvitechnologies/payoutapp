<?php
session_start();
if (empty($_SESSION['admin_user'])) {
    header('Location: index.php');
    exit();
}

require_once __DIR__ . '/config/db.php';
$pageTitle = 'Total Investors (Customers)';

$message = '';
$error = '';

// Handle Add Customer & Initial Investment
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action']) && $_POST['action'] === 'add_customer') {
    $name = trim($_POST['name'] ?? '');
    $mobile = trim($_POST['mobile_no'] ?? '');
    $area = trim($_POST['area'] ?? '');
    $address = trim($_POST['address'] ?? '');
    $amount = (float)($_POST['initial_amount'] ?? 0);
    $percentage = (float)($_POST['percentage_to_return'] ?? 0);
    $investDate = !empty($_POST['investment_date']) ? $_POST['investment_date'] : date('Y-m-d');
    $offset = (int)($_POST['payout_day_offset'] ?? 2);
    $notes = trim($_POST['notes'] ?? '');

    if (!empty($name) && !empty($mobile) && !empty($area) && $amount > 0 && $percentage > 0) {
        try {
            $pdo->beginTransaction();

            $stmt = $pdo->prepare("INSERT INTO customers (name, mobile_no, area, address) VALUES (?, ?, ?, ?)");
            $stmt->execute([$name, $mobile, $area, $address]);
            $customerId = $pdo->lastInsertId();

            $stmtInv = $pdo->prepare("INSERT INTO investments (customer_id, initial_amount, current_balance, percentage_to_return, investment_date, payout_day_offset, status, notes)
                                     VALUES (?, ?, ?, ?, ?, ?, 'active', ?)");
            $stmtInv->execute([$customerId, $amount, $amount, $percentage, $investDate, $offset, $notes]);
            $investmentId = $pdo->lastInsertId();

            // First payout calculation: 2 days after the monthly investment day
            // e.g. 10th of month + 2 days = 12th of next month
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
            $message = "Investor <strong>" . htmlspecialchars($name) . "</strong> and initial investment added successfully!";
        } catch (Exception $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            $error = "Error adding investor: " . $e->getMessage();
        }
    } else {
        $error = "Please fill in all required fields (Name, Mobile, Area, Amount, Percentage).";
    }
}

// Fetch all customers with their investments
$sql = "SELECT c.*,
               COALESCE(SUM(i.initial_amount), 0) AS total_invested,
               COALESCE(SUM(i.current_balance), 0) AS total_active_balance,
               COUNT(i.id) AS investment_count
        FROM customers c
        LEFT JOIN investments i ON c.id = i.customer_id
        GROUP BY c.id
        ORDER BY c.id DESC";
$customers = $pdo->query($sql)->fetchAll();

// Attach all investments to each customer
foreach ($customers as &$c) {
    $stmtInv = $pdo->prepare("SELECT * FROM investments WHERE customer_id = ? ORDER BY investment_date DESC");
    $stmtInv->execute([$c['id']]);
    $c['investments'] = $stmtInv->fetchAll();
}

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
            <h5 class="fw-bold mb-0 text-dark"><i class="fa-solid fa-users text-primary me-2"></i> All Registered Investors</h5>
            <small class="text-muted">Total: <?= count($customers) ?> investors (Customers can hold multiple investments)</small>
        </div>
        <div>
            <button type="button" class="btn btn-primary fw-semibold px-3" data-bs-toggle="modal" data-bs-target="#addInvestorModal">
                <i class="fa-solid fa-user-plus me-1"></i> Add New Investor
            </button>
        </div>
    </div>
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover align-middle mb-0">
                <thead>
                    <tr>
                        <th>Customer Name</th>
                        <th>Mobile No</th>
                        <th>Area</th>
                        <th>Total Invested</th>
                        <th>Active Balance</th>
                        <th>Investments & Rates</th>
                        <th class="text-center">Action</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if (empty($customers)): ?>
                        <tr>
                            <td colspan="7" class="text-center py-5 text-muted">No investors registered yet.</td>
                        </tr>
                    <?php else: ?>
                        <?php foreach ($customers as $c): ?>
                            <tr>
                                <td>
                                    <div class="fw-bold text-dark fs-6"><?= htmlspecialchars($c['name']) ?></div>
                                    <small class="text-muted"><i class="fa-solid fa-location-dot me-1"></i><?= htmlspecialchars($c['address'] ?? $c['area']) ?></small>
                                </td>
                                <td class="fw-semibold text-secondary">
                                    <i class="fa-solid fa-phone me-1 text-muted"></i><?= htmlspecialchars($c['mobile_no']) ?>
                                </td>
                                <td><span class="badge bg-light text-dark border"><?= htmlspecialchars($c['area']) ?></span></td>
                                <td class="fw-bold text-dark">₹<?= number_format($c['total_invested'], 2) ?></td>
                                <td class="fw-bold text-success">₹<?= number_format($c['total_active_balance'], 2) ?></td>
                                <td>
                                    <?php if (!empty($c['investments'])): ?>
                                        <div class="d-flex flex-column gap-1">
                                            <?php foreach ($c['investments'] as $inv): ?>
                                                <div class="small p-1 px-2 rounded border bg-light d-flex justify-content-between align-items-center">
                                                    <span>
                                                        <strong>₹<?= number_format($inv['current_balance'], 2) ?></strong>
                                                        <span class="badge bg-primary-subtle text-primary ms-1"><?= number_format($inv['percentage_to_return'], 2) ?>%</span>
                                                    </span>
                                                    <span class="text-muted ms-2" style="font-size: 0.75rem;">
                                                        <i class="fa-regular fa-calendar me-1"></i><?= date('d-M-Y', strtotime($inv['investment_date'])) ?>
                                                    </span>
                                                </div>
                                            <?php endforeach; ?>
                                        </div>
                                    <?php else: ?>
                                        <span class="text-muted small">No active investments</span>
                                    <?php endif; ?>
                                </td>
                                <td class="text-center">
                                    <div class="d-flex gap-1 justify-content-center">
                                        <a href="investments.php?customer_id=<?= $c['id'] ?>&action=new" class="btn btn-outline-primary btn-sm fw-semibold" title="Add Another Investment">
                                            <i class="fa-solid fa-plus me-1"></i> Add Investment
                                        </a>
                                        <a href="payouts.php?customer_id=<?= $c['id'] ?>" class="btn btn-outline-success btn-sm fw-semibold" title="View Payouts">
                                            <i class="fa-solid fa-receipt"></i>
                                        </a>
                                    </div>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- Add Investor & First Investment Modal -->
<div class="modal fade" id="addInvestorModal" tabindex="-1" aria-labelledby="addInvestorLabel" aria-hidden="true">
    <div class="modal-dialog modal-lg">
        <div class="modal-content">
            <form action="investors.php" method="POST">
                <input type="hidden" name="action" value="add_customer">
                <div class="modal-header">
                    <h5 class="modal-title fw-bold" id="addInvestorLabel"><i class="fa-solid fa-user-plus text-primary me-2"></i> Add New Investor</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body">
                    <h6 class="text-primary fw-bold mb-3 border-bottom pb-2">1. Customer Personal Details</h6>
                    <div class="row g-3 mb-4">
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Customer Full Name <span class="text-danger">*</span></label>
                            <input type="text" name="name" class="form-control" placeholder="e.g. Karthik Raja" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Mobile Number <span class="text-danger">*</span></label>
                            <input type="tel" name="mobile_no" class="form-control" placeholder="e.g. 9840123456" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Area / City <span class="text-danger">*</span></label>
                            <input type="text" name="area" class="form-control" placeholder="e.g. T. Nagar, Chennai" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Full Address (Optional)</label>
                            <input type="text" name="address" class="form-control" placeholder="e.g. 45 North Usman Road">
                        </div>
                    </div>

                    <h6 class="text-primary fw-bold mb-3 border-bottom pb-2">2. Initial Investment Details</h6>
                    <div class="row g-3">
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Investment Amount (₹) <span class="text-danger">*</span></label>
                            <input type="number" step="0.01" name="initial_amount" class="form-control fw-bold" placeholder="e.g. 1000000" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Percentage to Return (%) <span class="text-danger">*</span></label>
                            <input type="number" step="0.01" name="percentage_to_return" class="form-control fw-bold" placeholder="e.g. 2.0" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Investment Date <span class="text-danger">*</span></label>
                            <input type="date" name="investment_date" class="form-control" value="<?= date('Y-m-d') ?>" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Payout Offset Days (Default: 2 days after invest date)</label>
                            <input type="number" name="payout_day_offset" class="form-control" value="2" min="0" max="30">
                            <small class="text-muted" style="font-size: 0.75rem;">If customer invests on 10th, payout is due on 12th of month</small>
                        </div>
                        <div class="col-12">
                            <label class="form-label small fw-semibold">Notes / Agreement Details</label>
                            <textarea name="notes" class="form-control" rows="2" placeholder="Optional notes..."></textarea>
                        </div>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-light" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-primary fw-bold px-4">
                        <i class="fa-solid fa-save me-1"></i> Save Investor
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>

<?php if (isset($_GET['action']) && $_GET['action'] === 'new'): ?>
<script>
document.addEventListener('DOMContentLoaded', function() {
    var myModal = new bootstrap.Modal(document.getElementById('addInvestorModal'));
    myModal.show();
});
</script>
<?php endif; ?>

<?php include __DIR__ . '/includes/footer.php'; ?>
