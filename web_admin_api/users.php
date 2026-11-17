<?php
session_start();
if (empty($_SESSION['admin_user'])) {
    header('Location: index.php');
    exit();
}

require_once __DIR__ . '/config/db.php';
$pageTitle = 'App Users Management (Access Control)';

$message = '';
$error = '';

// Handle Create User
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action']) && $_POST['action'] === 'create_user') {
    $username = trim($_POST['username'] ?? '');
    $password = trim($_POST['password'] ?? '');
    $fullName = trim($_POST['full_name'] ?? '');
    $email = trim($_POST['email'] ?? '');
    $mobile = trim($_POST['mobile'] ?? '');
    $role = trim($_POST['role'] ?? 'operator');
    $status = trim($_POST['status'] ?? 'active');

    if (!empty($username) && !empty($password) && !empty($fullName)) {
        try {
            // Check username uniqueness
            $stmtChk = $pdo->prepare("SELECT id FROM users WHERE username = ?");
            $stmtChk->execute([$username]);
            if ($stmtChk->fetch()) {
                throw new Exception("Username '$username' is already taken.");
            }

            $hashedPassword = password_hash($password, PASSWORD_BCRYPT);
            $stmt = $pdo->prepare("INSERT INTO users (username, password, full_name, email, mobile, role, status)
                                   VALUES (?, ?, ?, ?, ?, ?, ?)");
            $stmt->execute([$username, $hashedPassword, $fullName, $email, $mobile, $role, $status]);

            $message = "App User <strong>" . htmlspecialchars($username) . "</strong> created successfully! This user can now log in to the Payout Mobile App.";
        } catch (Exception $e) {
            $error = $e->getMessage();
        }
    } else {
        $error = "Please fill in Username, Password, and Full Name.";
    }
}

// Handle Toggle Status
if (isset($_GET['toggle_id'])) {
    $toggleId = (int)$_GET['toggle_id'];
    $stmtUser = $pdo->prepare("SELECT status FROM users WHERE id = ?");
    $stmtUser->execute([$toggleId]);
    $currStatus = $stmtUser->fetchColumn();

    if ($currStatus) {
        $newStatus = ($currStatus === 'active') ? 'inactive' : 'active';
        $stmtUp = $pdo->prepare("UPDATE users SET status = ? WHERE id = ?");
        $stmtUp->execute([$newStatus, $toggleId]);
        $message = "User status updated to " . strtoupper($newStatus);
    }
}

// Fetch all users
$users = $pdo->query("SELECT id, username, full_name, email, mobile, role, status, created_at FROM users ORDER BY id DESC")->fetchAll();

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

<div class="row g-4">
    <!-- Form: Create User to Access the App -->
    <div class="col-lg-4">
        <div class="card shadow-sm">
            <div class="card-header bg-white py-3">
                <h6 class="fw-bold mb-0 text-dark"><i class="fa-solid fa-user-plus text-primary me-2"></i> Create Mobile App User</h6>
                <small class="text-muted">Create credentials for staff / field operators to log into the mobile app</small>
            </div>
            <div class="card-body">
                <form action="users.php" method="POST">
                    <input type="hidden" name="action" value="create_user">
                    
                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Username <span class="text-danger">*</span></label>
                        <input type="text" name="username" class="form-control" placeholder="e.g. operator2" required>
                    </div>

                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Password <span class="text-danger">*</span></label>
                        <input type="password" name="password" class="form-control" placeholder="Minimum 6 characters" required>
                    </div>

                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Full Name <span class="text-danger">*</span></label>
                        <input type="text" name="full_name" class="form-control" placeholder="e.g. Ramesh Kumar" required>
                    </div>

                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Mobile Number</label>
                        <input type="tel" name="mobile" class="form-control" placeholder="e.g. 9876543210">
                    </div>

                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Email Address</label>
                        <input type="email" name="email" class="form-control" placeholder="e.g. ramesh@payoutapp.com">
                    </div>

                    <div class="mb-3">
                        <label class="form-label small fw-semibold">Role</label>
                        <select name="role" class="form-select">
                            <option value="operator" selected>Operator (Mobile App Access)</option>
                            <option value="staff">Staff</option>
                            <option value="admin">Administrator</option>
                        </select>
                    </div>

                    <div class="mb-4">
                        <label class="form-label small fw-semibold">Account Status</label>
                        <select name="status" class="form-select">
                            <option value="active" selected>Active (Can login immediately)</option>
                            <option value="inactive">Inactive (Disabled)</option>
                        </select>
                    </div>

                    <button type="submit" class="btn btn-primary w-100 fw-bold py-2">
                        <i class="fa-solid fa-user-check me-1"></i> Create App User
                    </button>
                </form>
            </div>
        </div>
    </div>

    <!-- Table of Users -->
    <div class="col-lg-8">
        <div class="card shadow-sm">
            <div class="card-header bg-white py-3">
                <h6 class="fw-bold mb-0 text-dark"><i class="fa-solid fa-users-gear text-primary me-2"></i> Authorized Mobile App & Web Users</h6>
                <small class="text-muted">Total: <?= count($users) ?> users</small>
            </div>
            <div class="card-body p-0">
                <div class="table-responsive">
                    <table class="table table-hover align-middle mb-0">
                        <thead>
                            <tr>
                                <th>User</th>
                                <th>Contact</th>
                                <th>Role</th>
                                <th>Status</th>
                                <th>Created</th>
                                <th class="text-center">Action</th>
                            </tr>
                        </thead>
                        <tbody>
                            <?php foreach ($users as $u): ?>
                                <tr>
                                    <td>
                                        <div class="fw-bold text-dark"><?= htmlspecialchars($u['full_name']) ?></div>
                                        <small class="text-primary fw-semibold"><i class="fa-solid fa-at me-1"></i><?= htmlspecialchars($u['username']) ?></small>
                                    </td>
                                    <td>
                                        <div class="small"><?= htmlspecialchars($u['mobile'] ?: '-') ?></div>
                                        <small class="text-muted"><?= htmlspecialchars($u['email'] ?: '-') ?></small>
                                    </td>
                                    <td>
                                        <span class="badge bg-primary-subtle text-primary text-uppercase"><?= htmlspecialchars($u['role']) ?></span>
                                    </td>
                                    <td>
                                        <?php if ($u['status'] === 'active'): ?>
                                            <span class="badge bg-success-subtle text-success"><i class="fa-solid fa-circle-check me-1"></i> Active</span>
                                        <?php else: ?>
                                            <span class="badge bg-danger-subtle text-danger"><i class="fa-solid fa-ban me-1"></i> Inactive</span>
                                        <?php endif; ?>
                                    </td>
                                    <td><small class="text-muted"><?= date('d-M-Y', strtotime($u['created_at'])) ?></small></td>
                                    <td class="text-center">
                                        <?php if ($u['username'] !== 'admin'): ?>
                                            <a href="users.php?toggle_id=<?= $u['id'] ?>" class="btn btn-sm <?= $u['status'] === 'active' ? 'btn-outline-danger' : 'btn-outline-success' ?> fw-semibold">
                                                <?= $u['status'] === 'active' ? '<i class="fa-solid fa-ban me-1"></i> Deactivate' : '<i class="fa-solid fa-check me-1"></i> Activate' ?>
                                            </a>
                                        <?php else: ?>
                                            <span class="badge bg-light text-muted border">Protected</span>
                                        <?php endif; ?>
                                    </td>
                                </tr>
                            <?php endforeach; ?>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    </div>
</div>

<?php include __DIR__ . '/includes/footer.php'; ?>
