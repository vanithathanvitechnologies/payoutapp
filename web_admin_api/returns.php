<?php
session_start();
if (empty($_SESSION['admin_user'])) {
    header('Location: index.php');
    exit();
}

require_once __DIR__ . '/config/db.php';
$pageTitle = 'Return Section (Principal Repayment)';

$message = '';
$error = '';

// Handle Record Return
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action']) && $_POST['action'] === 'record_return') {
    $investmentId = (int)($_POST['investment_id'] ?? 0);
    $returnAmount = (float)($_POST['return_amount'] ?? 0);
    $returnDate = !empty($_POST['return_date']) ? $_POST['return_date'] : date('Y-m-d');
    $paymentMode = trim($_POST['payment_mode'] ?? 'Bank Transfer');
    $reference = trim($_POST['reference_no'] ?? '');
    $notes = trim($_POST['notes'] ?? '');
    $userId = (int)($_SESSION['admin_user']['id'] ?? 1);

    if ($investmentId > 0 && $returnAmount > 0) {
        try {
            $pdo->beginTransaction();

            $stmt = $pdo->prepare("SELECT * FROM investments WHERE id = ? FOR UPDATE");
            $stmt->execute([$investmentId]);
            $inv = $stmt->fetch();

            if (!$inv) {
                throw new Exception("Investment record not found.");
            }

            $prevBalance = (float)$inv['current_balance'];

            if ($returnAmount > $prevBalance) {
                throw new Exception("Return amount (₹" . number_format($returnAmount, 2) . ") exceeds current active balance (₹" . number_format($prevBalance, 2) . ")");
            }

            $newBalance = $prevBalance - $returnAmount;
            $newStatus = ($newBalance <= 0) ? 'closed' : 'active';

            // 1. Update investment active balance
            $stmtUp = $pdo->prepare("UPDATE investments SET current_balance = ?, status = ? WHERE id = ?");
            $stmtUp->execute([$newBalance, $newStatus, $investmentId]);

            // 2. Insert into principal_returns audit table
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
                $reference,
                $notes,
                $userId
            ]);

            // 3. Recalculate upcoming pending payouts so next month's payout calculates only on the new remaining balance!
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
                // If entire principal returned, cancel any upcoming pending payouts
                $stmtPayCancel = $pdo->prepare("UPDATE payouts
                                               SET status = 'cancelled',
                                                   notes = 'Cancelled due to complete principal repayment'
                                               WHERE investment_id = ? AND status = 'pending'");
                $stmtPayCancel->execute([$investmentId]);
            }

            $pdo->commit();
            $message = "Principal return of ₹" . number_format($returnAmount, 2) . " processed successfully! New active principal balance is ₹" . number_format($newBalance, 2) . ". Next month's payout updated accordingly.";
        } catch (Exception $e) {
            if ($pdo->inTransaction()) {
                $pdo->rollBack();
            }
            $error = $e->getMessage();
        }
    } else {
        $error = "Please provide valid investment and positive return amount.";
    }
}

// Fetch Active Investments for dropdown
$activeInvestments = $pdo->query("SELECT i.*, c.name AS customer_name, c.mobile_no, c.area
                                  FROM investments i
                                  JOIN customers c ON i.customer_id = c.id
                                  WHERE i.status = 'active' AND i.current_balance > 0
                                  ORDER BY c.name ASC")->fetchAll();

// Fetch Returns History
$sqlReturns = "SELECT r.*, c.name AS customer_name, c.mobile_no, c.area, i.percentage_to_return, u.full_name AS operator_name
               FROM principal_returns r
               JOIN customers c ON r.customer_id = c.id
               JOIN investments i ON r.investment_id = i.id
               LEFT JOIN users u ON r.created_by_user_id = u.id
               ORDER BY r.return_date DESC, r.id DESC";
$returnsHistory = $pdo->query($sqlReturns)->fetchAll();

// 1 Entry per Customer Summary
$sqlCustomerSummaries = "
    SELECT c.id AS customer_id, c.name AS customer_name, c.mobile_no, c.area,
           COALESCE(SUM(r.return_amount), 0) AS total_returned,
           COUNT(r.id) AS returns_count,
           MAX(r.return_date) AS latest_return_date,
           COALESCE((SELECT SUM(i.initial_amount) FROM investments i WHERE i.customer_id = c.id), 0) AS total_invested,
           COALESCE((SELECT SUM(i.current_balance) FROM investments i WHERE i.customer_id = c.id AND i.status = 'active'), 0) AS active_principal,
           COALESCE((SELECT AVG(i.percentage_to_return) FROM investments i WHERE i.customer_id = c.id AND i.status = 'active'), 0) AS avg_rate
    FROM customers c
    JOIN principal_returns r ON r.customer_id = c.id
    GROUP BY c.id, c.name, c.mobile_no, c.area
    ORDER BY latest_return_date DESC
";
$customerSummaries = $pdo->query($sqlCustomerSummaries)->fetchAll();

// Fetch all payouts for date-wise modal lookup
$allPayouts = $pdo->query("SELECT p.*, c.name AS customer_name FROM payouts p JOIN customers c ON p.customer_id = c.id ORDER BY p.due_date DESC")->fetchAll();

$preselectInv = isset($_GET['investment_id']) ? (int)$_GET['investment_id'] : 0;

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

<!-- Explanation Banner -->
<div class="card bg-primary-subtle border-primary mb-4">
    <div class="card-body">
        <h6 class="fw-bold text-primary mb-1"><i class="fa-solid fa-circle-info me-2"></i> Principal Return & Payout Recalculation Rule</h6>
        <p class="small text-muted mb-0">
            When a customer returns a portion of their investment (e.g. ₹5,00,000 returned out of ₹10,00,000),
            their remaining active principal becomes ₹5,00,000. <strong>Next month's payout will be generated strictly on the remaining ₹5,00,000</strong>.
            All returns and before/after balances are permanently audited here.
        </p>
    </div>
</div>

<div class="card shadow-sm mb-4">
    <div class="card-header bg-white py-3 d-flex justify-content-between align-items-center">
        <div>
            <h5 class="fw-bold mb-0 text-dark"><i class="fa-solid fa-users text-primary me-2"></i> Investor Return Summaries (1 Entry per Customer)</h5>
            <small class="text-muted"><?= count($customerSummaries) ?> customers with principal returns recorded</small>
        </div>
        <div>
            <button type="button" class="btn btn-primary fw-semibold px-3" data-bs-toggle="modal" data-bs-target="#recordReturnModal">
                <i class="fa-solid fa-hand-holding-dollar me-1"></i> Record Principal Return
            </button>
        </div>
    </div>
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover align-middle mb-0">
                <thead>
                    <tr>
                        <th>Customer Name</th>
                        <th>Total Invested</th>
                        <th>Total Returned</th>
                        <th>Active Balance</th>
                        <th>Monthly Payout</th>
                        <th>Returns Count</th>
                        <th>Last Return Date</th>
                        <th class="text-center">Action</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if (empty($customerSummaries)): ?>
                        <tr><td colspan="8" class="text-center py-5 text-muted">No principal returns recorded yet.</td></tr>
                    <?php else: ?>
                        <?php foreach ($customerSummaries as $cs): 
                            $monthlyPayout = ($cs['active_principal'] * $cs['avg_rate']) / 100.0;
                        ?>
                            <tr>
                                <td>
                                    <div class="fw-bold text-dark fs-6"><?= htmlspecialchars($cs['customer_name']) ?></div>
                                    <small class="text-muted"><i class="fa-solid fa-phone me-1"></i><?= htmlspecialchars($cs['mobile_no']) ?> &bull; <?= htmlspecialchars($cs['area']) ?></small>
                                </td>
                                <td class="fw-semibold">₹<?= number_format($cs['total_invested'], 2) ?></td>
                                <td class="fw-bold text-danger">- ₹<?= number_format($cs['total_returned'], 2) ?></td>
                                <td class="fw-bold text-success fs-6">₹<?= number_format($cs['active_principal'], 2) ?></td>
                                <td class="fw-bold text-primary">₹<?= number_format($monthlyPayout, 2) ?>/mo <small class="text-muted">(<?= number_format($cs['avg_rate'], 1) ?>%)</small></td>
                                <td><span class="badge bg-secondary-subtle text-secondary fw-semibold"><?= $cs['returns_count'] ?> return<?= $cs['returns_count'] > 1 ? 's' : '' ?></span></td>
                                <td>
                                    <span class="badge bg-light text-dark border">
                                        <i class="fa-regular fa-calendar me-1"></i><?= date('d-M-Y', strtotime($cs['latest_return_date'])) ?>
                                    </span>
                                </td>
                                <td class="text-center">
                                    <button type="button" class="btn btn-outline-primary btn-sm fw-semibold px-3" data-bs-toggle="modal" data-bs-target="#historyModal<?= $cs['customer_id'] ?>">
                                        <i class="fa-solid fa-clock-rotate-left me-1"></i> Full History
                                    </button>
                                </td>
                            </tr>
                        <?php endforeach; ?>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- Date-Wise Transaction History Modals for Each Customer -->
<?php foreach ($customerSummaries as $cs): 
    // Collect all returns for this customer
    $cReturns = array_filter($returnsHistory, fn($r) => $r['customer_id'] == $cs['customer_id']);
    // Collect all payouts for this customer
    $cPayouts = array_filter($allPayouts, fn($p) => $p['customer_id'] == $cs['customer_id']);

    // Build unified date-wise events
    $events = [];
    foreach ($cReturns as $r) {
        $events[] = [
            'date' => $r['return_date'],
            'type' => 'return',
            'title' => 'Principal Capital Return',
            'amount' => (float)$r['return_amount'],
            'mode' => $r['payment_mode'],
            'ref' => $r['reference_no'],
            'notes' => $r['notes'],
            'balance' => 'Balance: ₹' . number_format($r['previous_balance'], 2) . ' ➔ ₹' . number_format($r['new_balance'], 2)
        ];
    }
    foreach ($cPayouts as $p) {
        $isPaid = $p['status'] === 'paid';
        $events[] = [
            'date' => $isPaid ? ($p['payment_date'] ?: $p['due_date']) : $p['due_date'],
            'type' => $isPaid ? 'payout_paid' : 'payout_pending',
            'title' => $isPaid ? 'Monthly Payout (Paid)' : 'Monthly Payout (Pending Due)',
            'amount' => $isPaid ? (float)$p['paid_amount'] : (float)$p['percentage_amount'],
            'mode' => $p['payment_mode'] ?: ($isPaid ? 'Cash' : 'Scheduled'),
            'ref' => $p['payment_reference'],
            'notes' => $p['notes'],
            'balance' => 'Rate: ' . number_format($p['percentage_value'], 2) . '%'
        ];
    }
    // Sort events newest date first
    usort($events, fn($a, $b) => strcmp($b['date'], $a['date']));
?>
<div class="modal fade" id="historyModal<?= $cs['customer_id'] ?>" tabindex="-1" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-scrollable">
        <div class="modal-content">
            <div class="modal-header bg-light">
                <div>
                    <h5 class="modal-title fw-bold text-dark"><i class="fa-solid fa-clock-rotate-left text-primary me-2"></i> Complete Date-Wise History</h5>
                    <small class="text-muted"><?= htmlspecialchars($cs['customer_name']) ?> &bull; <?= htmlspecialchars($cs['mobile_no']) ?> &bull; <?= htmlspecialchars($cs['area']) ?></small>
                </div>
                <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <div class="modal-body p-0">
                <!-- Summary KPI Row -->
                <div class="p-3 bg-primary text-white d-flex justify-content-around text-center">
                    <div>
                        <div class="small opacity-75">Total Invested</div>
                        <div class="fw-bold fs-6">₹<?= number_format($cs['total_invested'], 2) ?></div>
                    </div>
                    <div>
                        <div class="small opacity-75">Total Returned</div>
                        <div class="fw-bold fs-6">- ₹<?= number_format($cs['total_returned'], 2) ?></div>
                    </div>
                    <div>
                        <div class="small opacity-75">Active Balance</div>
                        <div class="fw-bold fs-6">₹<?= number_format($cs['active_principal'], 2) ?></div>
                    </div>
                </div>

                <div class="table-responsive">
                    <table class="table table-hover align-middle mb-0">
                        <thead class="table-light">
                            <tr>
                                <th>Date</th>
                                <th>Type</th>
                                <th>Event & Subtitle</th>
                                <th>Amount</th>
                                <th>Mode & Ref</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php if (empty($events)): ?>
                                <tr><td colspan="5" class="text-center py-4 text-muted">No transactions found.</td></tr>
                            <?php else: ?>
                                <?php foreach ($events as $ev): ?>
                                    <tr>
                                        <td>
                                            <span class="badge bg-light text-dark border">
                                                <i class="fa-regular fa-calendar me-1"></i><?= date('d-M-Y', strtotime($ev['date'])) ?>
                                            </span>
                                        </td>
                                        <td>
                                            <?php if ($ev['type'] === 'return'): ?>
                                                <span class="badge bg-info-subtle text-info-emphasis border"><i class="fa-solid fa-rotate-left me-1"></i> Return</span>
                                            <?php elseif ($ev['type'] === 'payout_paid'): ?>
                                                <span class="badge bg-success-subtle text-success-emphasis border"><i class="fa-solid fa-check me-1"></i> Paid</span>
                                            <?php else: ?>
                                                <span class="badge bg-warning-subtle text-warning-emphasis border"><i class="fa-solid fa-hourglass-half me-1"></i> Pending</span>
                                            <?php endif; ?>
                                        </td>
                                        <td>
                                            <div class="fw-semibold text-dark"><?= htmlspecialchars($ev['title']) ?></div>
                                            <small class="text-muted"><?= htmlspecialchars($ev['balance']) ?></small>
                                            <?php if (!empty($ev['notes'])): ?>
                                                <br><small class="text-secondary fst-italic"><?= htmlspecialchars($ev['notes']) ?></small>
                                            <?php endif; ?>
                                        </td>
                                        <td class="fw-bold <?= $ev['type'] === 'return' ? 'text-danger' : ($ev['type'] === 'payout_paid' ? 'text-success' : 'text-primary') ?>">
                                            <?= $ev['type'] === 'return' ? '- ' : '' ?>₹<?= number_format($ev['amount'], 2) ?>
                                        </td>
                                        <td>
                                            <div class="small fw-semibold"><?= htmlspecialchars($ev['mode']) ?></div>
                                            <?php if (!empty($ev['ref'])): ?>
                                                <small class="text-muted"><?= htmlspecialchars($ev['ref']) ?></small>
                                            <?php endif; ?>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            <?php endif; ?>
                        </tbody>
                    </table>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-secondary btn-sm" data-bs-dismiss="modal">Close</button>
            </div>
        </div>
    </div>
</div>
<?php endforeach; ?>

<div class="card shadow-sm mb-4">
    <div class="card-header bg-white py-3 d-flex justify-content-between align-items-center">
        <div>
            <h5 class="fw-bold mb-0 text-dark"><i class="fa-solid fa-list-check text-secondary me-2"></i> Individual Return Transactions Log</h5>
            <small class="text-muted">Audit log of all <?= count($returnsHistory) ?> return transactions</small>
        </div>
    </div>
    <div class="card-body p-0">
        <div class="table-responsive">
            <table class="table table-hover align-middle mb-0">
                <thead>
                    <tr>
                        <th>Date</th>
                        <th>Customer Name</th>
                        <th>Returned Amount</th>
                        <th>Previous Balance</th>
                        <th>New Active Balance</th>
                        <th>Next Monthly Payout</th>
                        <th>Payment Mode</th>
                        <th>Reference / Notes</th>
                        <th>Processed By</th>
                    </tr>
                </thead>
                <tbody>
                    <?php if (empty($returnsHistory)): ?>
                        <tr><td colspan="9" class="text-center py-5 text-muted">No principal returns recorded yet.</td></tr>
                    <?php else: ?>
                        <?php foreach ($returnsHistory as $ret): 
                            $nextMonthly = ($ret['new_balance'] * $ret['percentage_to_return']) / 100.0;
                        ?>
                            <tr>
                                <td>
                                    <span class="badge bg-light text-dark border">
                                        <i class="fa-regular fa-calendar me-1"></i><?= date('d-M-Y', strtotime($ret['return_date'])) ?>
                                    </span>
                                </td>
                                <td>
                                    <div class="fw-bold text-dark"><?= htmlspecialchars($ret['customer_name']) ?></div>
                                    <small class="text-muted"><?= htmlspecialchars($ret['mobile_no']) ?> &bull; <?= htmlspecialchars($ret['area']) ?></small>
                                </td>
                                <td class="fw-bold text-danger fs-6">- ₹<?= number_format($ret['return_amount'], 2) ?></td>
                                <td class="text-muted">₹<?= number_format($ret['previous_balance'], 2) ?></td>
                                <td class="fw-bold text-success">₹<?= number_format($ret['new_balance'], 2) ?></td>
                                <td class="fw-bold text-primary">₹<?= number_format($nextMonthly, 2) ?>/mo</td>
                                <td><span class="badge bg-light text-dark border"><?= htmlspecialchars($ret['payment_mode']) ?></span></td>
                                <td>
                                    <div class="small fw-semibold"><?= htmlspecialchars($ret['reference_no'] ?: '-') ?></div>
                                    <small class="text-muted"><?= htmlspecialchars($ret['notes'] ?: '') ?></small>
                                </td>
                                <td><small class="text-muted"><?= htmlspecialchars($ret['operator_name'] ?? 'Admin') ?></small></td>
                            </tr>
                        <?php endforeach; ?>
                    <?php endif; ?>
                </tbody>
            </table>
        </div>
    </div>
</div>

<!-- Record Return Modal -->
<div class="modal fade" id="recordReturnModal" tabindex="-1" aria-labelledby="recordReturnLabel" aria-hidden="true">
    <div class="modal-dialog modal-lg">
        <div class="modal-content">
            <form action="returns.php" method="POST">
                <input type="hidden" name="action" value="record_return">
                <div class="modal-header">
                    <h5 class="modal-title fw-bold" id="recordReturnLabel"><i class="fa-solid fa-rotate-left text-primary me-2"></i> Record Principal Return / Repayment</h5>
                    <button type="button" class="btn-close" data-bs-dismiss="modal" aria-label="Close"></button>
                </div>
                <div class="modal-body">
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Select Customer Investment <span class="text-danger">*</span></label>
                        <select name="investment_id" id="selectInvestment" class="form-select" required>
                            <option value="">-- Choose Investment --</option>
                            <?php foreach ($activeInvestments as $ai): ?>
                                <option value="<?= $ai['id'] ?>"
                                    data-balance="<?= $ai['current_balance'] ?>"
                                    data-rate="<?= $ai['percentage_to_return'] ?>"
                                    <?= $preselectInv === (int)$ai['id'] ? 'selected' : '' ?>>
                                    <?= htmlspecialchars($ai['customer_name']) ?> — Active Balance: ₹<?= number_format($ai['current_balance'], 2) ?> (<?= $ai['percentage_to_return'] ?>%)
                                </option>
                            <?php endforeach; ?>
                        </select>
                    </div>

                    <!-- Live Calculation Card -->
                    <div id="calcBox" class="p-3 bg-light rounded border mb-3 d-none">
                        <div class="row text-center">
                            <div class="col-4">
                                <div class="text-muted small">Current Active Balance</div>
                                <div class="fw-bold text-dark fs-6" id="dispCurrBal">₹0.00</div>
                            </div>
                            <div class="col-4">
                                <div class="text-muted small">Amount to Return</div>
                                <div class="fw-bold text-danger fs-6" id="dispRetAmt">₹0.00</div>
                            </div>
                            <div class="col-4">
                                <div class="text-muted small">New Balance (for next payout)</div>
                                <div class="fw-bold text-success fs-6" id="dispNewBal">₹0.00</div>
                            </div>
                        </div>
                        <div class="text-center mt-2 pt-2 border-top small text-primary fw-semibold" id="dispNextPayout">
                            Next monthly payout will be: ₹0.00
                        </div>
                    </div>

                    <div class="row g-3 mb-3">
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Return Amount (₹) <span class="text-danger">*</span></label>
                            <input type="number" step="0.01" name="return_amount" id="returnAmountInput" class="form-control fw-bold fs-5" placeholder="e.g. 500000" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Return Date <span class="text-danger">*</span></label>
                            <input type="date" name="return_date" class="form-control" value="<?= date('Y-m-d') ?>" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Payment Mode <span class="text-danger">*</span></label>
                            <select name="payment_mode" class="form-select" required>
                                <option value="Bank Transfer">Bank Transfer (NEFT/RTGS/IMPS)</option>
                                <option value="UPI / GPay / PhonePe">UPI / GPay / PhonePe</option>
                                <option value="Cash">Cash</option>
                                <option value="Cheque">Cheque</option>
                            </select>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label small fw-semibold">Transaction / Reference No (Optional)</label>
                            <input type="text" name="reference_no" class="form-control" placeholder="e.g. NEFT89217291">
                        </div>
                        <div class="col-12">
                            <label class="form-label small fw-semibold">Notes / Reason</label>
                            <textarea name="notes" class="form-control" rows="2" placeholder="e.g. Customer returned partial principal of 5 Lakhs"></textarea>
                        </div>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-light" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-danger fw-bold px-4">
                        <i class="fa-solid fa-check me-1"></i> Confirm Principal Return
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>

<script>
document.addEventListener('DOMContentLoaded', function() {
    const select = document.getElementById('selectInvestment');
    const input = document.getElementById('returnAmountInput');
    const calcBox = document.getElementById('calcBox');
    const dispCurrBal = document.getElementById('dispCurrBal');
    const dispRetAmt = document.getElementById('dispRetAmt');
    const dispNewBal = document.getElementById('dispNewBal');
    const dispNextPayout = document.getElementById('dispNextPayout');

    function updateCalc() {
        const option = select.options[select.selectedIndex];
        if (!option || !option.value) {
            calcBox.classList.add('d-none');
            return;
        }

        calcBox.classList.remove('d-none');
        const currBal = parseFloat(option.dataset.balance) || 0;
        const rate = parseFloat(option.dataset.rate) || 0;
        const retAmt = parseFloat(input.value) || 0;
        const newBal = Math.max(0, currBal - retAmt);
        const nextMonthly = (newBal * rate) / 100.0;

        dispCurrBal.textContent = '₹' + currBal.toLocaleString('en-IN', {minimumFractionDigits: 2});
        dispRetAmt.textContent = '₹' + retAmt.toLocaleString('en-IN', {minimumFractionDigits: 2});
        dispNewBal.textContent = '₹' + newBal.toLocaleString('en-IN', {minimumFractionDigits: 2});
        dispNextPayout.textContent = 'Next monthly payout will be: ₹' + nextMonthly.toLocaleString('en-IN', {minimumFractionDigits: 2}) + ' (' + rate + '% of ₹' + newBal.toLocaleString('en-IN') + ')';
    }

    select.addEventListener('change', updateCalc);
    input.addEventListener('input', updateCalc);

    if (select.value) {
        updateCalc();
    }
});
</script>

<?php if ((isset($_GET['action']) && $_GET['action'] === 'new') || $preselectInv > 0): ?>
<script>
document.addEventListener('DOMContentLoaded', function() {
    var myModal = new bootstrap.Modal(document.getElementById('recordReturnModal'));
    myModal.show();
});
</script>
<?php endif; ?>

<?php include __DIR__ . '/includes/footer.php'; ?>
