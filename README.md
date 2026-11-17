# 💰 Payout App & Web Admin Portal

A full-stack financial investment management, payout calculation, and principal repayment system consisting of:
1. **Flutter Mobile Application** (`payout_app/`) with Biometric (Face ID / Thumb) Authentication, Investors directory, Payout tracking, and Principal Return workflows.
2. **PHP + MySQL Web Admin Portal & REST API** (`web_admin_api/`) for managing mobile app users, investors, multiple investments, payouts, returns, and reports.

---

## 🚀 Key Features Implemented

### 1. 🔐 Biometric Login Screen (Face ID / Thumb Fingerprint)
- **First Time Login**:
  - The operator enters their **Username** and **Password** (created via the Web Admin).
  - Upon successful authentication, the app prompts: *"Set Up Biometric Login? Next time you can log in instantly using Face ID or Fingerprint without typing your username and password again."*
- **Subsequent Logins**:
  - The app **directly triggers Biometric Authentication** (Fingerprint / Face ID scanner).
  - Once verified, it navigates straight to the Dashboard.
  - The username/password form is **not** displayed unless explicitly requested or reset.

---

### 2. 📊 Dashboard
- **Total No. of Investors** (KPI Card):
  - Tapping this card navigates to the **Investors Directory**, displaying:
    - Customer Name
    - Mobile Number
    - Area / Address
    - Total Invested Amount & Active Principal Balance
    - Return Percentage (%)
    - Investment Date list
- **Multiple Investments per Customer**:
  - A single customer can make multiple investments at different times with different return percentages.
  - Quick "+ Add Investment" button on every customer card.
- **Payout Schedule Filter Tabs**:
  - 📅 **Today's Payouts**: Payouts due today.
  - 📅 **Next Week's Payouts**: Payouts due within the next 7 days.
  - 📅 **This Month's Payouts**: All payouts due within the current month.

---

### 3. 💸 Payout Section & Scheduling Rule
- **Pending Payout List**:
  - Shows: Customer Name, Investment Amount, Percentage Value (%), Percentage Amount (Payout due), Paid Amount, and a **"Paid" button**.
- **Payout Scheduling Rule**:
  - If a customer invested on the **10th**, their monthly payout is scheduled **2 days after (12th of each month)**.
- **Recording Payment ("Paid" Button)**:
  - Tapping **"Paid"** opens a modal/sheet prompting for:
    - **Payment Date** (Date picker, defaults to today)
    - **Payment Mode** (Cash, UPI / GPay / PhonePe, Bank Transfer, Cheque)
    - **Paid Amount** (Prefilled with percentage return amount, editable)
    - **Reference / Notes** (UTR, Cheque number)
  - Once saved:
    - The record updates to `PAID` and moves to the **Paid List**.
    - Next month's payout is **automatically scheduled** based on the current active balance.
    - All payment history is maintained in audit reports.

---

### 4. 🔄 Return Section (Principal Return & Dynamic Recalculation)
- **Principal Repayment Rule**:
  - *Example*: A customer invested **₹10,00,000** at **2%** (Monthly Payout = **₹20,000**).
  - If the customer returns **₹5,00,000**:
    - Previous Active Balance: **₹10,00,000**
    - Return Amount: **₹5,00,000**
    - New Active Balance: **₹5,00,000**
    - **Next month's payout is generated strictly on ₹5,00,000**:
      $$\text{Payout} = 5,00,000 \times 2\% = ₹10,000$$
- Captures:
  - Customer & Investment selected
  - Amount returned
  - Return date
  - Payment mode & transaction reference
  - Notes / reason
- Automatically updates remaining active capital and updates any upcoming pending payouts so they recalculate only on the remaining balance.

---

### 5. 🌐 Web Admin Portal (PHP + MySQL)
- **App User Creation & Access Management** (`users.php`):
  - Super Admin can create accounts for operators/staff who can access the mobile app.
  - Fields: Username, Password, Full Name, Email, Mobile, Role (`operator`/`admin`), and Status (`active`/`inactive`).
  - Active toggle to instantly grant or revoke mobile app access.
- **Dashboard & Sections**:
  - KPI statistics (Total Investors, Active Capital, Pending Payouts, Total Returned).
  - Today, Next Week, and This Month payout schedule lists.
  - Full Investor & Multiple Investment Management.
  - Payout processing with "Paid" confirmation modals.
  - Principal Return recording with live recalculation preview.
  - Date-filtered Payout and Return Reports with CSV export.

---

## 🛠️ Setup & Running Instructions

### Step 1: Start Web Admin Backend (PHP + MySQL)

#### Option A: Using XAMPP
1. Copy or symlink `web_admin_api` into your XAMPP `htdocs` folder:
   ```powershell
   # Copy to XAMPP htdocs
   Copy-Item -Recurse "e:\flutter\payoutapp\web_admin_api" "C:\xampp\htdocs\payoutapp\web_admin_api"
   ```
2. Start **Apache** and **MySQL** in the XAMPP Control Panel.
3. Open phpMyAdmin (`http://localhost/phpmyadmin`), create database `payout_db`, and import `web_admin_api/schema.sql`.
   *(Note: `config/db.php` also auto-creates the database and tables upon first run!)*
4. Open the Web Admin in your browser:
   ```
   http://localhost/payoutapp/web_admin_api/
   ```
   - **Default Admin Username**: `admin`
   - **Default Password**: `password123`
   - Or Operator: `operator1` / `pass123`

#### Option B: Using PHP Built-in Server
From PowerShell / Terminal:
```powershell
cd e:\flutter\payoutapp\web_admin_api
C:\xampp\php\php.exe -S 0.0.0.0:8000
```
Then visit: `http://localhost:8000/`

---

### Step 2: Create Mobile App Users
1. Log in to the Web Admin (`http://localhost/payoutapp/web_admin_api/` or `http://localhost:8000/`).
2. Go to **App Users (Access)** in the sidebar (`users.php`).
3. Fill in:
   - **Username**: e.g., `operator2`
   - **Password**: e.g., `pass123`
   - **Full Name**: e.g., `Ramesh Kumar`
   - **Role**: `Operator`
4. Click **Create App User**. This user can immediately log in to the Flutter mobile app!

---

### Step 3: Run the Flutter Mobile App
```powershell
cd e:\flutter\payoutapp\payout_app
flutter run
```

#### Configuring Server API URL in Mobile App:
- **Default Production Base URL**: `https://ttbilling.in/payoutapp/web_admin_api/`
- Local XAMPP / Dev: `http://localhost/payoutapp/web_admin_api/`
- Android Emulator: `http://10.0.2.2/payoutapp/web_admin_api/`
- The app automatically appends `/api` to request endpoints like `/login.php`, `/payouts.php`, `/investors.php`, etc.
