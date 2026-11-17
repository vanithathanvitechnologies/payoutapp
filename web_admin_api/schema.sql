

-- 1. App Users Table (For Mobile App & Web Admin Access)
CREATE TABLE IF NOT EXISTS `users` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `username` VARCHAR(50) NOT NULL UNIQUE,
    `password` VARCHAR(255) NOT NULL,
    `full_name` VARCHAR(100) NOT NULL,
    `email` VARCHAR(100) DEFAULT NULL,
    `mobile` VARCHAR(20) DEFAULT NULL,
    `role` ENUM('admin', 'staff', 'operator') DEFAULT 'operator',
    `status` ENUM('active', 'inactive') DEFAULT 'active',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2. Customers / Investors Table
CREATE TABLE IF NOT EXISTS `customers` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `name` VARCHAR(100) NOT NULL,
    `mobile_no` VARCHAR(20) NOT NULL,
    `area` VARCHAR(100) NOT NULL,
    `address` TEXT DEFAULT NULL,
    -- Capital type: 'investor' = invested with us (we pay payouts), 'investment' = we invested with them (they pay us)
    `capital_type` ENUM('investor', 'investment') NOT NULL DEFAULT 'investor',
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX `idx_mobile` (`mobile_no`),
    INDEX `idx_name` (`name`),
    INDEX `idx_area` (`area`),
    INDEX `idx_capital_type` (`capital_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 3. Investments Table (A customer can have multiple investments)
CREATE TABLE IF NOT EXISTS `investments` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `customer_id` INT NOT NULL,
    `initial_amount` DECIMAL(15,2) NOT NULL,
    `current_balance` DECIMAL(15,2) NOT NULL,
    `percentage_to_return` DECIMAL(6,2) NOT NULL,
    `investment_date` DATE NOT NULL,
    `payout_day_offset` INT DEFAULT 2, -- Payout is 2 days after the investment day of month
    `payout_cycle` ENUM('monthly') DEFAULT 'monthly',
    `status` ENUM('active', 'closed') DEFAULT 'active',
    `notes` TEXT DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`customer_id`) REFERENCES `customers`(`id`) ON DELETE CASCADE,
    INDEX `idx_status` (`status`),
    INDEX `idx_investment_date` (`investment_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 4. Payouts Table
CREATE TABLE IF NOT EXISTS `payouts` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `investment_id` INT NOT NULL,
    `customer_id` INT NOT NULL,
    `due_date` DATE NOT NULL,
    `principal_amount` DECIMAL(15,2) NOT NULL,
    `percentage_value` DECIMAL(6,2) NOT NULL,
    `percentage_amount` DECIMAL(15,2) NOT NULL,
    `paid_amount` DECIMAL(15,2) DEFAULT 0.00,
    `status` ENUM('pending', 'paid', 'cancelled') DEFAULT 'pending',
    `payment_date` DATE DEFAULT NULL,
    `payment_mode` VARCHAR(50) DEFAULT NULL, -- Cash, GPay/UPI, Bank Transfer, Cheque
    `payment_reference` VARCHAR(100) DEFAULT NULL,
    `paid_by_user_id` INT DEFAULT NULL,
    `notes` TEXT DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    `updated_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (`investment_id`) REFERENCES `investments`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`customer_id`) REFERENCES `customers`(`id`) ON DELETE CASCADE,
    INDEX `idx_due_date` (`due_date`),
    INDEX `idx_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 5. Principal Returns Table (When customer returns part or all of the principal amount)
CREATE TABLE IF NOT EXISTS `principal_returns` (
    `id` INT AUTO_INCREMENT PRIMARY KEY,
    `investment_id` INT NOT NULL,
    `customer_id` INT NOT NULL,
    `return_amount` DECIMAL(15,2) NOT NULL,
    `previous_balance` DECIMAL(15,2) NOT NULL,
    `new_balance` DECIMAL(15,2) NOT NULL,
    `return_date` DATE NOT NULL,
    `payment_mode` VARCHAR(50) NOT NULL,
    `reference_no` VARCHAR(100) DEFAULT NULL,
    `notes` TEXT DEFAULT NULL,
    `created_by_user_id` INT DEFAULT NULL,
    `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (`investment_id`) REFERENCES `investments`(`id`) ON DELETE CASCADE,
    FOREIGN KEY (`customer_id`) REFERENCES `customers`(`id`) ON DELETE CASCADE,
    INDEX `idx_return_date` (`return_date`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =======================================================
-- Initial Seed Data
-- =======================================================

-- Default Admin User: username: admin, password: password123 (hashed with bcrypt)
-- Also a mobile app operator: operator1 / pass123
INSERT INTO `users` (`id`, `username`, `password`, `full_name`, `email`, `mobile`, `role`, `status`) VALUES
(1, 'admin', '$2y$10$wK1RkYq7iT5w2GgR58gLheRsl.lA7mKkL5pTsh9yNfCjB9yM8W1zS', 'Super Administrator', 'admin@payoutapp.com', '9876543210', 'admin', 'active'),
(2, 'operator1', '$2y$10$wK1RkYq7iT5w2GgR58gLheRsl.lA7mKkL5pTsh9yNfCjB9yM8W1zS', 'Field Operator', 'operator1@payoutapp.com', '9876543211', 'operator', 'active')
ON DUPLICATE KEY UPDATE `id`=`id`;
