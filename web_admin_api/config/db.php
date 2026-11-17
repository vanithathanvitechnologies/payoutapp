<?php
/**
 * Database Connection & Global Configuration
 * Payout App Web Admin & REST API
 */

date_default_timezone_set('Asia/Kolkata');

// Custom error & exception handlers to guarantee JSON responses (never empty Apache 500)
error_reporting(E_ALL);
ini_set('display_errors', '0');

set_exception_handler(function(Throwable $e) {
    http_response_code(500);
    header("Content-Type: application/json; charset=utf-8");
    header("Access-Control-Allow-Origin: *");
    echo json_encode([
        'success' => false,
        'message' => 'Backend Error: ' . $e->getMessage(),
        'file' => basename($e->getFile()),
        'line' => $e->getLine()
    ], JSON_UNESCAPED_UNICODE);
    exit();
});

set_error_handler(function($severity, $message, $file, $line) {
    if (!(error_reporting() & $severity)) {
        return false;
    }
    // Only terminate on critical/fatal errors
    if (!in_array($severity, [E_USER_ERROR, E_RECOVERABLE_ERROR], true)) {
        return false; // let PHP handle standard warnings/notices without crashing
    }
    http_response_code(500);
    if (!headers_sent()) {
        header("Content-Type: application/json; charset=utf-8");
        header("Access-Control-Allow-Origin: *");
    }
    echo json_encode([
        'success' => false,
        'message' => 'Backend Error: ' . $message,
        'file' => basename($file),
        'line' => $line
    ], JSON_UNESCAPED_UNICODE);
    exit();
});

// Allow CORS for mobile app requests
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS");
header("Access-Control-Allow-Headers: Content-Type, Authorization, X-Requested-With");

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
    http_response_code(200);
    exit();
}

$db_host = 'localhost';
$db_port = '';
$db_name = 'ttbilling_payoutapp';
$db_user = 'ttbilling_payoutapp';
$db_pass = 'ttbilling_payoutapp';// default XAMPP password is empty


try {
    // Attempt connecting to MySQL
    $dsn = "mysql:host={$db_host};port={$db_port};charset=utf8mb4";
    $pdo = new PDO($dsn, $db_user, $db_pass, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);

    // Ensure database exists
    $pdo->exec("CREATE DATABASE IF NOT EXISTS `{$db_name}` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;");
    $pdo->exec("USE `{$db_name}`;");

    // Initialize tables if needed
    initDatabaseTables($pdo);

} catch (PDOException $e) {
    // If MySQL connection fails (e.g. MySQL not yet started in XAMPP),
    // fallback gracefully to a local SQLite database in storage directory so testing is seamless!
    $sqlite_dir = __DIR__ . '/../storage';
    if (!is_dir($sqlite_dir)) {
        mkdir($sqlite_dir, 0777, true);
    }
    $sqlite_file = $sqlite_dir . '/payout_app.sqlite';
    try {
        $pdo = new PDO("sqlite:" . $sqlite_file);
        $pdo->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
        $pdo->setAttribute(PDO::ATTR_DEFAULT_FETCH_MODE, PDO::FETCH_ASSOC);
        initSqliteDatabase($pdo);
    } catch (Exception $ex) {
        die(json_encode([
            'success' => false,
            'message' => 'Database connection failed: ' . $e->getMessage()
        ]));
    }
}

/**
 * Initialize MySQL tables if they don't exist
 */
function initDatabaseTables(PDO $pdo) {
    $schemaFile = __DIR__ . '/../schema.sql';
    if (file_exists($schemaFile)) {
        $check = $pdo->query("SHOW TABLES LIKE 'users'")->fetch();
        if (!$check) {
            $sql = file_get_contents($schemaFile);
            $pdo->exec($sql);
        }
    }

    // Migration: Capital type column on customers
    // 'investor'   = people who invest with us (we pay them monthly payouts & return principal)
    // 'investment' = parties we invested our money with (they pay us payouts & return principal)
    try {
        $col = $pdo->query("SHOW COLUMNS FROM `customers` LIKE 'capital_type'")->fetch();
        if (!$col) {
            $pdo->exec("ALTER TABLE `customers` ADD COLUMN `capital_type` ENUM('investor', 'investment') NOT NULL DEFAULT 'investor' AFTER `address`");
            $pdo->exec("ALTER TABLE `customers` ADD INDEX `idx_capital_type` (`capital_type`)");
        }
    } catch (Exception $e) {
        // Table might not exist yet or alter already applied
    }

    // Migration: created_by_user_id on customers (per-user data isolation)
    try {
        $col2 = $pdo->query("SHOW COLUMNS FROM `customers` LIKE 'created_by_user_id'")->fetch();
        if (!$col2) {
            $pdo->exec("ALTER TABLE `customers` ADD COLUMN `created_by_user_id` INT DEFAULT NULL AFTER `capital_type`");
            $pdo->exec("ALTER TABLE `customers` ADD INDEX `idx_created_by_user` (`created_by_user_id`)");
        }
        // Assign any legacy existing records to user 1 (Admin) so they don't disappear
        $pdo->exec("UPDATE `customers` SET `created_by_user_id` = 1 WHERE `created_by_user_id` IS NULL");
    } catch (Exception $e) {
        // Column may already exist or table not ready — ignore
    }

    // Auto-clean any duplicate pending payouts for the same investment & due date
    try {
        $pdo->exec("DELETE p1 FROM payouts p1 INNER JOIN payouts p2 WHERE p1.id > p2.id AND p1.investment_id = p2.investment_id AND p1.due_date = p2.due_date AND p1.status = 'pending' AND p2.status = 'pending'");
    } catch (Exception $e) {
        // Ignore if payouts table not created yet
    }
}

/**
 * Normalize the capital type coming from a request.
 * Returns 'investor', 'investment' or '' (when not provided / invalid and $allowEmpty).
 */
if (!function_exists('normalizeCapitalType')) {
    function normalizeCapitalType($value, $allowEmpty = true) {
        $value = strtolower(trim((string)($value ?? '')));
        if (in_array($value, ['investor', 'investment'], true)) {
            return $value;
        }
        return $allowEmpty ? '' : 'investor';
    }
}

/**
 * Initialize SQLite database if MySQL is not available
 */
function initSqliteDatabase(PDO $pdo) {
    $pdo->exec("
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            username TEXT NOT NULL UNIQUE,
            password TEXT NOT NULL,
            full_name TEXT NOT NULL,
            email TEXT,
            mobile TEXT,
            role TEXT DEFAULT 'operator',
            status TEXT DEFAULT 'active',
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        );

        CREATE TABLE IF NOT EXISTS customers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            mobile_no TEXT NOT NULL,
            area TEXT NOT NULL,
            address TEXT,
            capital_type TEXT NOT NULL DEFAULT 'investor',
            created_by_user_id INTEGER DEFAULT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        );

        CREATE TABLE IF NOT EXISTS investments (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            customer_id INTEGER NOT NULL,
            initial_amount REAL NOT NULL,
            current_balance REAL NOT NULL,
            percentage_to_return REAL NOT NULL,
            investment_date TEXT NOT NULL,
            payout_day_offset INTEGER DEFAULT 2,
            payout_cycle TEXT DEFAULT 'monthly',
            status TEXT DEFAULT 'active',
            notes TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        );

        CREATE TABLE IF NOT EXISTS payouts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            investment_id INTEGER NOT NULL,
            customer_id INTEGER NOT NULL,
            due_date TEXT NOT NULL,
            principal_amount REAL NOT NULL,
            percentage_value REAL NOT NULL,
            percentage_amount REAL NOT NULL,
            paid_amount REAL DEFAULT 0,
            status TEXT DEFAULT 'pending',
            payment_date TEXT,
            payment_mode TEXT,
            payment_reference TEXT,
            paid_by_user_id INTEGER,
            notes TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        );

        CREATE TABLE IF NOT EXISTS principal_returns (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            investment_id INTEGER NOT NULL,
            customer_id INTEGER NOT NULL,
            return_amount REAL NOT NULL,
            previous_balance REAL NOT NULL,
            new_balance REAL NOT NULL,
            return_date TEXT NOT NULL,
            payment_mode TEXT NOT NULL,
            reference_no TEXT,
            notes TEXT,
            created_by_user_id INTEGER,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        );
    ");

    // Migration: Capital type column on customers ('investor' | 'investment')
    $hasCapitalType = false;
    foreach ($pdo->query("PRAGMA table_info(customers)")->fetchAll() as $colInfo) {
        if (($colInfo['name'] ?? '') === 'capital_type') {
            $hasCapitalType = true;
            break;
        }
    }
    if (!$hasCapitalType) {
        $pdo->exec("ALTER TABLE customers ADD COLUMN capital_type TEXT NOT NULL DEFAULT 'investor'");
    }

    // Migration: created_by_user_id on customers (per-user data isolation)
    $hasCreatedBy = false;
    foreach ($pdo->query("PRAGMA table_info(customers)")->fetchAll() as $colInfo) {
        if (($colInfo['name'] ?? '') === 'created_by_user_id') {
            $hasCreatedBy = true;
            break;
        }
    }
    if (!$hasCreatedBy) {
        $pdo->exec("ALTER TABLE customers ADD COLUMN created_by_user_id INTEGER DEFAULT NULL");
    }

    // Insert initial users if empty
    $count = $pdo->query("SELECT COUNT(*) FROM users")->fetchColumn();
    if ($count == 0) {
        $hash = password_hash('password123', PASSWORD_BCRYPT);
        $pdo->prepare("INSERT INTO users (username, password, full_name, email, mobile, role, status) VALUES (?, ?, ?, ?, ?, ?, ?)")
            ->execute(['admin', $hash, 'Super Administrator', 'admin@payoutapp.com', '9876543210', 'admin', 'active']);
        $pdo->prepare("INSERT INTO users (username, password, full_name, email, mobile, role, status) VALUES (?, ?, ?, ?, ?, ?, ?)")
            ->execute(['operator1', $hash, 'Field Operator', 'operator1@payoutapp.com', '9876543211', 'operator', 'active']);

        // Only create default users for authentication - no dummy data!
        // Only entries added by user will appear.
    }
}

/**
 * Standard JSON Response helper
 */
function jsonResponse($data, $statusCode = 200) {
    http_response_code($statusCode);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($data, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE);
    exit();
}

/**
 * Get Request Body helper
 */
function getJsonInput() {
    $raw = file_get_contents('php://input');
    $data = json_decode($raw, true);
    if (!empty($data)) {
        return $data;
    }
    return $_POST;
}
