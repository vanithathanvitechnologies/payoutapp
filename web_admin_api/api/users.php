<?php
require_once __DIR__ . '/../config/db.php';

header('Content-Type: application/json; charset=utf-8');

$method = $_SERVER['REQUEST_METHOD'];

if ($method === 'GET') {
    // List all users
    $stmt = $pdo->query("SELECT id, username, full_name, email, mobile, role, status, created_at FROM users ORDER BY id DESC");
    $users = $stmt->fetchAll();

    jsonResponse([
        'success' => true,
        'count' => count($users),
        'data' => $users
    ]);

} elseif ($method === 'POST') {
    $input = getJsonInput();
    $action = $input['action'] ?? 'create';

    if ($action === 'create') {
        $username = trim($input['username'] ?? '');
        $password = trim($input['password'] ?? '');
        $fullName = trim($input['full_name'] ?? '');
        $email = trim($input['email'] ?? '');
        $mobile = trim($input['mobile'] ?? '');
        $role = trim($input['role'] ?? 'operator');
        $status = trim($input['status'] ?? 'active');

        if (empty($username) || empty($password) || empty($fullName)) {
            jsonResponse(['success' => false, 'message' => 'Username, Password, and Full Name are required'], 400);
        }

        // Check if username already exists
        $stmtChk = $pdo->prepare("SELECT id FROM users WHERE username = ?");
        $stmtChk->execute([$username]);
        if ($stmtChk->fetch()) {
            jsonResponse(['success' => false, 'message' => 'Username already exists'], 409);
        }

        $hashedPassword = password_hash($password, PASSWORD_BCRYPT);

        $stmt = $pdo->prepare("INSERT INTO users (username, password, full_name, email, mobile, role, status)
                               VALUES (?, ?, ?, ?, ?, ?, ?)");
        $stmt->execute([$username, $hashedPassword, $fullName, $email, $mobile, $role, $status]);
        $userId = $pdo->lastInsertId();

        jsonResponse([
            'success' => true,
            'message' => 'User created successfully! This user can now log in to the Payout Mobile App.',
            'user' => [
                'id' => (int)$userId,
                'username' => $username,
                'full_name' => $fullName,
                'role' => $role,
                'status' => $status
            ]
        ], 201);

    } elseif ($action === 'toggle_status') {
        $userId = (int)($input['user_id'] ?? 0);
        $newStatus = trim($input['status'] ?? 'active');

        if ($userId <= 0) {
            jsonResponse(['success' => false, 'message' => 'User ID required'], 400);
        }

        $stmt = $pdo->prepare("UPDATE users SET status = ? WHERE id = ?");
        $stmt->execute([$newStatus, $userId]);

        jsonResponse([
            'success' => true,
            'message' => 'User status updated to ' . $newStatus
        ]);
    }
}
