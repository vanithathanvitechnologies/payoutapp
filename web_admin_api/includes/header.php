<?php
if (session_status() === PHP_SESSION_NONE) {
    session_start();
}
$currentUser = $_SESSION['admin_user'] ?? null;
$page = basename($_SERVER['PHP_SELF'], '.php');
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?= $pageTitle ?? 'Payout App - Admin Portal' ?></title>
    <!-- Bootstrap 5 CSS -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.2/dist/css/bootstrap.min.css" rel="stylesheet">
    <!-- FontAwesome 6 -->
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.2/css/all.min.css">
    <!-- Google Fonts -->
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <style>
        :root {
            --primary: #4f46e5;
            --primary-dark: #3730a3;
            --secondary: #0ea5e9;
            --success: #10b981;
            --warning: #f59e0b;
            --danger: #ef4444;
            --sidebar-bg: #0f172a;
            --body-bg: #f8fafc;
        }
        body {
            font-family: 'Plus Jakarta Sans', sans-serif;
            background-color: var(--body-bg);
            color: #1e293b;
        }
        .sidebar {
            width: 260px;
            min-height: 100vh;
            background-color: var(--sidebar-bg);
            color: #94a3b8;
            position: fixed;
            top: 0;
            bottom: 0;
            left: 0;
            z-index: 100;
            padding-top: 1rem;
            transition: all 0.3s;
        }
        .sidebar .brand {
            padding: 1rem 1.5rem;
            display: flex;
            align-items: center;
            gap: 12px;
            color: #fff;
            font-weight: 700;
            font-size: 1.25rem;
            border-bottom: 1px solid #1e293b;
        }
        .sidebar .brand i {
            color: #6366f1;
            font-size: 1.5rem;
        }
        .sidebar-menu {
            padding: 1rem 0.75rem;
            list-style: none;
            margin: 0;
        }
        .sidebar-menu li a {
            display: flex;
            align-items: center;
            gap: 12px;
            padding: 0.75rem 1rem;
            color: #94a3b8;
            text-decoration: none;
            border-radius: 8px;
            font-weight: 500;
            margin-bottom: 4px;
            transition: all 0.2s;
        }
        .sidebar-menu li a:hover, .sidebar-menu li a.active {
            background-color: #1e293b;
            color: #fff;
        }
        .sidebar-menu li a.active {
            background-color: var(--primary);
            color: #fff;
        }
        .main-content {
            margin-left: 260px;
            padding: 2rem;
            min-height: 100vh;
        }
        .card {
            border: none;
            border-radius: 12px;
            box-shadow: 0 1px 3px rgba(0,0,0,0.05), 0 1px 2px rgba(0,0,0,0.03);
            background: #fff;
        }
        .stat-card {
            padding: 1.5rem;
            border-radius: 12px;
            display: flex;
            align-items: center;
            justify-content: space-between;
        }
        .stat-icon {
            width: 48px;
            height: 48px;
            border-radius: 10px;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 1.5rem;
        }
        .badge-pending {
            background-color: #fef3c7;
            color: #b45309;
            font-weight: 600;
        }
        .badge-paid {
            background-color: #d1fae5;
            color: #047857;
            font-weight: 600;
        }
        .table > :not(caption) > * > * {
            padding: 0.85rem 1rem;
            vertical-align: middle;
        }
        .table thead th {
            background-color: #f1f5f9;
            color: #475569;
            font-size: 0.8rem;
            text-transform: uppercase;
            letter-spacing: 0.05em;
            border-bottom: none;
        }
        @media (max-width: 991px) {
            .sidebar { margin-left: -260px; }
            .sidebar.active { margin-left: 0; }
            .main-content { margin-left: 0; }
        }
    </style>
</head>
<body>

<?php if ($currentUser || $page !== 'index'): ?>
<aside class="sidebar">
    <div class="brand">
        <i class="fa-solid fa-wallet"></i>
        <span>Payout App</span>
    </div>
    <ul class="sidebar-menu">
        <li>
            <a href="dashboard.php" class="<?= $page === 'dashboard' ? 'active' : '' ?>">
                <i class="fa-solid fa-chart-pie"></i> Dashboard
            </a>
        </li>
        <li>
            <a href="investors.php" class="<?= $page === 'investors' ? 'active' : '' ?>">
                <i class="fa-solid fa-users"></i> Total Investors
            </a>
        </li>
        <li>
            <a href="investments.php" class="<?= $page === 'investments' ? 'active' : '' ?>">
                <i class="fa-solid fa-hand-holding-dollar"></i> Investments
            </a>
        </li>
        <li>
            <a href="payouts.php" class="<?= $page === 'payouts' ? 'active' : '' ?>">
                <i class="fa-solid fa-money-bill-transfer"></i> Payout Section
            </a>
        </li>
        <li>
            <a href="returns.php" class="<?= $page === 'returns' ? 'active' : '' ?>">
                <i class="fa-solid fa-rotate-left"></i> Return Section
            </a>
        </li>
        <li>
            <a href="reports.php" class="<?= $page === 'reports' ? 'active' : '' ?>">
                <i class="fa-solid fa-file-invoice-dollar"></i> Reports
            </a>
        </li>
        <li class="mt-3 text-uppercase px-3 small text-muted" style="font-size: 0.7rem; font-weight: 700;">Admin Management</li>
        <li>
            <a href="users.php" class="<?= $page === 'users' ? 'active' : '' ?>">
                <i class="fa-solid fa-user-shield"></i> App Users (Access)
            </a>
        </li>
        <li class="mt-4">
            <a href="logout.php" class="text-danger">
                <i class="fa-solid fa-arrow-right-from-bracket"></i> Logout
            </a>
        </li>
    </ul>
</aside>
<main class="main-content">
    <header class="d-flex justify-content-between align-items-center mb-4">
        <div>
            <h4 class="mb-0 fw-bold"><?= $pageTitle ?? 'Dashboard' ?></h4>
            <small class="text-muted">Payout & Investor Management System</small>
        </div>
        <div class="d-flex align-items-center gap-3">
            <span class="badge bg-primary-subtle text-primary border border-primary px-3 py-2 rounded-pill">
                <i class="fa-solid fa-user me-1"></i> <?= htmlspecialchars($currentUser['full_name'] ?? 'Super Admin') ?>
            </span>
        </div>
    </header>
<?php endif; ?>
