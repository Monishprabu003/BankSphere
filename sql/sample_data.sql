-- ============================================================================
-- BankSphere — Digital Banking Platform
-- Hexaware Mavericks Python Foundation Training (Incremental Capstone)
-- ============================================================================
-- Task     : S1-T4 — Insert Sample Data (Jira: BS-4)
-- Sprint   : Sprint 1 — Database Development
-- Database : BankSphereDB
-- RDBMS    : MySQL 8.0+ / MySQL 9.6 (macOS ARM64)
-- Schema   : Matches sql/schema.sql exactly (6 tables, 30 columns, 4 FKs)
-- ============================================================================
-- Seed Record Counts:
--   Customer    : 10 records
--   Branch      : 10 records (standalone)
--   Account     : 15 records (Savings & Checking; Active/Inactive/Frozen/Closed)
--   Transaction : 30 records (15 Deposit, 8 Withdrawal, 7 Transfer)
--   Card        : 15 records (Active, Blocked, Expired; masked card numbers)
--   FraudFlag   : 10 records (5 Reviewed, 5 Unreviewed; 1:N demonstrated on #20)
-- ============================================================================
-- Safety, Re-run & Reconciliation Notes:
--   1. INTENDED FOR EMPTY TABLES ONLY.
--      Run sql/schema.sql first on a clean BankSphereDB instance.
--   2. Duplicate-insertion protection:
--      Explicit deterministic primary-key IDs are supplied in every INSERT
--      without INSERT IGNORE or ON DUPLICATE KEY UPDATE. Re-running this
--      script against populated tables fails fast with Error 1062 (Duplicate
--      entry) instead of inserting duplicate rows or silently overwriting data.
--   3. Atomicity:
--      All six table inserts execute inside START TRANSACTION ... COMMIT.
--      If run interactively and an error occurs, execute ROLLBACK; to undo
--      partial changes. No DROP, TRUNCATE, or DELETE statements are used,
--      and foreign-key checks remain ENABLED throughout.
--   4. Transaction sign convention & exact balance reconciliation:
--        Deposit    : AccountID Balance += Amount          (RelatedAccountID NULL)
--        Withdrawal : AccountID Balance -= Amount          (RelatedAccountID NULL)
--        Transfer   : AccountID Balance -= Amount,
--                     RelatedAccountID Balance += Amount   (valid AccountID)
--      Every Account.Balance below matches the net sum of the 30 sample
--      transactions exactly (including Account 12 Closed at 0.00).
--   5. Fictional data only:
--      Indian customer names, branch cities, masked card numbers, synthetic
--      NationalID values (IND-BSP-100xx), and reserved @example.com emails.
--      No database credentials are hardcoded in this script.
--   6. Default values exercised:
--      Account.Status uses DEFAULT ('Active') on selected rows.
--      FraudFlag.Reviewed uses DEFAULT (FALSE) on selected rows.
-- ============================================================================

USE BankSphereDB;

START TRANSACTION;

-- ----------------------------------------------------------------------------
-- 1. Customer (10 records)
-- Fictional Indian customers with unique @example.com emails and NationalIDs.
-- ----------------------------------------------------------------------------
INSERT INTO Customer (CustomerID, FirstName, LastName, Email, NationalID)
VALUES
    (1,  'Aarav',   'Sharma',      'aarav.sharma@example.com',      'IND-BSP-10001'),
    (2,  'Priya',   'Nair',        'priya.nair@example.com',        'IND-BSP-10002'),
    (3,  'Rohan',   'Patel',       'rohan.patel@example.com',       'IND-BSP-10003'),
    (4,  'Ananya',  'Iyer',        'ananya.iyer@example.com',       'IND-BSP-10004'),
    (5,  'Vikram',  'Reddy',       'vikram.reddy@example.com',      'IND-BSP-10005'),
    (6,  'Meera',   'Kulkarni',    'meera.kulkarni@example.com',    'IND-BSP-10006'),
    (7,  'Karthik', 'Menon',       'karthik.menon@example.com',     'IND-BSP-10007'),
    (8,  'Sneha',   'Deshmukh',    'sneha.deshmukh@example.com',    'IND-BSP-10008'),
    (9,  'Arjun',   'Verma',       'arjun.verma@example.com',       'IND-BSP-10009'),
    (10, 'Divya',   'Subramanian', 'divya.subramanian@example.com', 'IND-BSP-10010');

-- ----------------------------------------------------------------------------
-- 2. Branch (10 records — Standalone)
-- BankSphere branch locations across major Indian cities.
-- ----------------------------------------------------------------------------
INSERT INTO Branch (BranchID, BranchName, City)
VALUES
    (1,  'BankSphere Fort Main Branch',       'Mumbai'),
    (2,  'BankSphere Indiranagar Branch',     'Bengaluru'),
    (3,  'BankSphere Anna Nagar Branch',      'Chennai'),
    (4,  'BankSphere Banjara Hills Branch',   'Hyderabad'),
    (5,  'BankSphere Shivajinagar Branch',    'Pune'),
    (6,  'BankSphere Connaught Place Branch', 'New Delhi'),
    (7,  'BankSphere Salt Lake Branch',       'Kolkata'),
    (8,  'BankSphere Navrangpura Branch',     'Ahmedabad'),
    (9,  'BankSphere Marine Drive Branch',    'Kochi'),
    (10, 'BankSphere Malviya Nagar Branch',   'Jaipur');

-- ----------------------------------------------------------------------------
-- 3. Account (15 records)
-- Every customer owns at least one account; five customers hold two accounts.
-- Balances exactly equal the net effect of the 30 transactions inserted below.
-- Status DEFAULT ('Active') is exercised on rows 13, 14, and 15.
-- ----------------------------------------------------------------------------
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate, Status)
VALUES
    (1,  1,  'Savings',   80000.00, '2024-01-15', 'Active'),
    (2,  1,  'Checking',  80000.00, '2024-03-10', 'Active'),
    (3,  2,  'Savings',  112499.50, '2024-02-20', 'Active'),
    (4,  2,  'Checking',  40000.00, '2024-06-05', 'Inactive'),
    (5,  3,  'Savings',   45000.00, '2024-04-12', 'Active'),
    (6,  4,  'Checking',  72999.25, '2024-05-01', 'Active'),
    (7,  4,  'Savings',   80000.00, '2024-07-18', 'Active'),
    (8,  5,  'Savings',   40000.00, '2024-08-22', 'Frozen'),
    (9,  6,  'Checking',  97000.00, '2024-09-14', 'Active'),
    (10, 6,  'Savings',   38000.00, '2024-10-03', 'Active'),
    (11, 7,  'Savings',  150000.00, '2024-11-11', 'Active'),
    (12, 8,  'Checking',      0.00, '2024-12-01', 'Closed'),
    (13, 9,  'Savings',  112499.75, '2025-01-20', DEFAULT),
    (14, 9,  'Checking',  95000.00, '2025-02-14', DEFAULT),
    (15, 10, 'Savings',   92000.00, '2025-03-08', DEFAULT);

-- ----------------------------------------------------------------------------
-- 4. Transaction (30 records)
-- 15 Deposits (opening funding), 8 Withdrawals, 7 Transfers.
-- RelatedAccountID is NULL for Deposit/Withdrawal and valid AccountID for Transfer.
-- All amounts satisfy CHECK (Amount > 0); dates >= owning account OpenedDate.
-- ----------------------------------------------------------------------------
INSERT INTO `Transaction` (TransactionID, AccountID, TransactionType, Amount, TransactionDate, RelatedAccountID)
VALUES
    -- Deposits (15 records — one funding deposit per account)
    (1,  1,  'Deposit',    120000.00, '2025-04-01 09:15:00', NULL),
    (2,  2,  'Deposit',     85000.00, '2025-04-02 10:30:00', NULL),
    (3,  3,  'Deposit',     95000.00, '2025-04-03 11:05:00', NULL),
    (4,  4,  'Deposit',     40000.00, '2025-04-04 14:20:00', NULL),
    (5,  5,  'Deposit',    150000.00, '2025-04-05 09:45:00', NULL),
    (6,  6,  'Deposit',    110000.00, '2025-04-06 16:10:00', NULL),
    (7,  7,  'Deposit',     65000.00, '2025-04-07 10:00:00', NULL),
    (8,  8,  'Deposit',    200000.00, '2025-04-08 13:15:00', NULL),
    (9,  9,  'Deposit',     75000.00, '2025-04-09 15:40:00', NULL),
    (10, 10, 'Deposit',     50000.00, '2025-04-10 09:25:00', NULL),
    (11, 11, 'Deposit',     90000.00, '2025-04-11 11:50:00', NULL),
    (12, 12, 'Deposit',     30000.00, '2025-04-12 12:15:00', NULL),
    (13, 13, 'Deposit',    140000.00, '2025-04-13 10:20:00', NULL),
    (14, 14, 'Deposit',     60000.00, '2025-04-14 17:05:00', NULL),
    (15, 15, 'Deposit',     80000.00, '2025-04-15 09:10:00', NULL),

    -- Withdrawals (8 records)
    (16, 1,  'Withdrawal',  15000.00, '2025-05-02 18:20:00', NULL),
    (17, 3,  'Withdrawal',  12500.50, '2025-05-05 13:45:00', NULL),
    (18, 5,  'Withdrawal',  45000.00, '2025-05-08 21:30:00', NULL),
    (19, 6,  'Withdrawal',  22000.75, '2025-05-12 16:00:00', NULL),
    (20, 8,  'Withdrawal',  85000.00, '2025-05-15 02:14:00', NULL),
    (21, 9,  'Withdrawal',  18000.00, '2025-05-18 11:35:00', NULL),
    (22, 12, 'Withdrawal',  30000.00, '2025-05-20 14:50:00', NULL),
    (23, 13, 'Withdrawal',  27500.25, '2025-05-22 19:10:00', NULL),

    -- Transfers (7 records — AccountID debited, RelatedAccountID credited)
    (24, 1,  'Transfer',    25000.00, '2025-06-01 10:05:00', 2),
    (25, 2,  'Transfer',    30000.00, '2025-06-03 15:22:00', 3),
    (26, 5,  'Transfer',    60000.00, '2025-06-06 03:40:00', 11),
    (27, 6,  'Transfer',    15000.00, '2025-06-10 12:18:00', 7),
    (28, 8,  'Transfer',    75000.00, '2025-06-12 23:55:00', 14),
    (29, 10, 'Transfer',    12000.00, '2025-06-15 09:30:00', 15),
    (30, 14, 'Transfer',    40000.00, '2025-06-18 01:48:00', 9);

-- ----------------------------------------------------------------------------
-- 5. Card (15 records)
-- Fictional masked card numbers only (19 chars, fits VARCHAR(20)).
-- Scenarios: 9 Active, 3 Blocked, 3 Expired.
-- ----------------------------------------------------------------------------
INSERT INTO Card (CardID, AccountID, CardNumberMasked, ExpiryDate, Status)
VALUES
    (1,  1,  '****-****-****-4101', '2028-01-31', 'Active'),
    (2,  2,  '****-****-****-4102', '2028-03-31', 'Active'),
    (3,  3,  '****-****-****-4201', '2029-02-28', 'Active'),
    (4,  4,  '****-****-****-4202', '2025-06-30', 'Expired'),
    (5,  5,  '****-****-****-4301', '2028-04-30', 'Active'),
    (6,  6,  '****-****-****-4401', '2028-05-31', 'Active'),
    (7,  7,  '****-****-****-4402', '2029-07-31', 'Active'),
    (8,  8,  '****-****-****-4501', '2027-08-31', 'Blocked'),
    (9,  9,  '****-****-****-4601', '2028-09-30', 'Active'),
    (10, 10, '****-****-****-4602', '2025-10-31', 'Expired'),
    (11, 11, '****-****-****-4701', '2029-11-30', 'Active'),
    (12, 12, '****-****-****-4801', '2025-11-30', 'Expired'),
    (13, 13, '****-****-****-4901', '2029-01-31', 'Active'),
    (14, 14, '****-****-****-4902', '2028-02-29', 'Blocked'),
    (15, 15, '****-****-****-5001', '2027-03-31', 'Blocked');

-- ----------------------------------------------------------------------------
-- 6. FraudFlag (10 records)
-- Mix of Reviewed (TRUE, 5 records) and Unreviewed (FALSE, 5 records).
-- Transaction 20 has 2 flags to demonstrate the 1:N Transaction -> FraudFlag link.
-- Reviewed DEFAULT (FALSE) is exercised on rows 2, 3, and 4.
-- ----------------------------------------------------------------------------
INSERT INTO FraudFlag (FlagID, TransactionID, Reason, FlaggedOn, Reviewed)
VALUES
    (1,  18, 'Unusually large late-night ATM withdrawal exceeding typical pattern',    '2025-05-08 21:35:00', TRUE),
    (2,  20, 'High-value off-hours withdrawal from savings account at 02:14 IST',      '2025-05-15 02:18:00', DEFAULT),
    (3,  20, 'Velocity alert: rapid withdrawal followed by elevated risk score',       '2025-05-15 02:25:00', DEFAULT),
    (4,  26, 'Large inter-customer transfer initiated during non-business hours',      '2025-06-06 03:45:00', DEFAULT),
    (5,  28, 'Suspicious near-midnight transfer from frozen-review candidate account', '2025-06-13 00:02:00', TRUE),
    (6,  30, 'High-value transfer executed at 01:48 IST from new checking account',    '2025-06-18 01:52:00', FALSE),
    (7,  22, 'Full balance withdrawal depleting account prior to closure request',     '2025-05-20 15:00:00', TRUE),
    (8,  25, 'Cross-customer transfer flagged for manual beneficiary verification',    '2025-06-03 15:30:00', TRUE),
    (9,  24, 'Internal transfer amount matches automated threshold review rule',       '2025-06-01 10:12:00', TRUE),
    (10, 23, 'Elevated evening withdrawal volume compared to 30-day average',          '2025-05-22 19:20:00', FALSE);

COMMIT;

-- ============================================================================
-- Verification Queries (Read-Only)
-- ============================================================================

-- 1. Row counts across all six tables
SELECT 'Customer'    AS TableName, COUNT(*) AS RecordCount, 10 AS ExpectedCount FROM Customer
UNION ALL
SELECT 'Branch',                   COUNT(*),                10                  FROM Branch
UNION ALL
SELECT 'Account',                  COUNT(*),                15                  FROM Account
UNION ALL
SELECT 'Transaction',              COUNT(*),                30                  FROM `Transaction`
UNION ALL
SELECT 'Card',                     COUNT(*),                15                  FROM Card
UNION ALL
SELECT 'FraudFlag',                COUNT(*),                10                  FROM FraudFlag;

-- 2. Inspect seeded data
SELECT CustomerID, FirstName, LastName, Email, NationalID FROM Customer ORDER BY CustomerID;
SELECT BranchID, BranchName, City FROM Branch ORDER BY BranchID;
SELECT AccountID, CustomerID, AccountType, Balance, OpenedDate, Status FROM Account ORDER BY AccountID;
SELECT TransactionID, AccountID, TransactionType, Amount, TransactionDate, RelatedAccountID FROM `Transaction` ORDER BY TransactionID;
SELECT CardID, AccountID, CardNumberMasked, ExpiryDate, Status FROM Card ORDER BY CardID;
SELECT FlagID, TransactionID, Reason, FlaggedOn, Reviewed FROM FraudFlag ORDER BY FlagID;

-- 3. Balance reconciliation check (Expected BalanceDiff = 0.00 for all 15 accounts)
SELECT
    a.AccountID,
    a.Status,
    a.Balance AS StoredBalance,
    COALESCE(SUM(CASE
        WHEN t.TransactionType = 'Deposit'    AND t.AccountID = a.AccountID        THEN  t.Amount
        WHEN t.TransactionType = 'Withdrawal' AND t.AccountID = a.AccountID        THEN -t.Amount
        WHEN t.TransactionType = 'Transfer'   AND t.AccountID = a.AccountID        THEN -t.Amount
        WHEN t.TransactionType = 'Transfer'   AND t.RelatedAccountID = a.AccountID THEN  t.Amount
        ELSE 0.00
    END), 0.00) AS ReconciledBalance,
    a.Balance - COALESCE(SUM(CASE
        WHEN t.TransactionType = 'Deposit'    AND t.AccountID = a.AccountID        THEN  t.Amount
        WHEN t.TransactionType = 'Withdrawal' AND t.AccountID = a.AccountID        THEN -t.Amount
        WHEN t.TransactionType = 'Transfer'   AND t.AccountID = a.AccountID        THEN -t.Amount
        WHEN t.TransactionType = 'Transfer'   AND t.RelatedAccountID = a.AccountID THEN  t.Amount
        ELSE 0.00
    END), 0.00) AS BalanceDiff
FROM Account a
LEFT JOIN `Transaction` t
    ON t.AccountID = a.AccountID
    OR t.RelatedAccountID = a.AccountID
GROUP BY a.AccountID, a.Status, a.Balance
ORDER BY a.AccountID;
