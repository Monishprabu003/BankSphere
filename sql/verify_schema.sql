-- ============================================================================
-- BankSphere — Digital Banking Platform
-- Hexaware Mavericks Python Foundation Training (Incremental Capstone)
-- ============================================================================
-- Task     : S1-T5 — Verify the Schema (Jira: BS-5)
-- Sprint   : Sprint 1 — Database Development
-- Database : BankSphereDB
-- RDBMS    : MySQL 8.0+ / MySQL 9.6 (macOS ARM64)
-- Scope    : Section 3.3 & Section 6.2 schema and constraint verification
-- ============================================================================
-- HOW TO EXECUTE SAFELY (DO NOT RUN WITHOUT --force):
--   mysql --force --table -u root -p < sql/verify_schema.sql
--
-- EXPECTED vs. UNEXPECTED ERRORS:
--   - Expected constraint errors are explicitly tagged before each test:
--       [EXPECTED ERROR 1048]  NOT NULL violation
--       [EXPECTED ERROR 1062]  PRIMARY KEY / UNIQUE duplicate entry
--       [EXPECTED ERROR 1452]  FOREIGN KEY parent row missing
--       [EXPECTED ERROR 3819]  CHECK constraint violation
--   - ANY other error code (e.g., 1064 syntax, 1146 missing table,
--     1054 unknown column, 1364 no default) OR an [EXPECTED ERROR ...] test
--     that succeeds without raising its error is an UNEXPECTED FAILURE.
--
-- IMPORTANT NOTES:
--   1. The --force (-f) flag instructs the mysql client to continue executing
--      subsequent tests after EXPECTED constraint errors. Without --force,
--      mysql halts on the first intentional error.
--   2. All mutating constraint tests run inside START TRANSACTION ... ROLLBACK
--      so existing sample records remain completely unchanged.
--   3. Negative test IDs (-9001 to -9009) are compatible with the signed INT
--      primary keys in sql/schema.sql and avoid unnecessarily advancing InnoDB
--      AUTO_INCREMENT counters. Nonexistent parent FK tests use -99999.
--   4. Foreign-key checks remain ENABLED throughout. No DROP, TRUNCATE,
--      DELETE, ALTER TABLE, or schema modifications are executed.
--   5. Preflight limitation: Plain MySQL batch SQL has no top-level IF/EXIT
--      outside stored procedures (deliberately omitted to avoid creating
--      extra database objects). Section 2B computes @preflight_ok and flags
--      any failure clearly; if you see FAIL/STOP, do not execute Section 3
--      in isolation and resolve the preflight issue first.
--   6. No database credentials are hardcoded in this script.
-- ============================================================================

USE BankSphereDB;

-- ============================================================================
-- SECTION 1: SCHEMA METADATA VERIFICATION (READ-ONLY)
-- ============================================================================

-- TC-META-01: Verify all 6 tables exist with InnoDB engine and utf8mb4 charset
-- Expected: 6 rows (Account, Branch, Card, Customer, FraudFlag, Transaction)
SELECT
    TABLE_NAME,
    ENGINE,
    TABLE_COLLATION
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'BankSphereDB'
ORDER BY TABLE_NAME;

-- TC-META-02: Verify columns, data types, nullability, defaults, PK, AUTO_INCREMENT
-- Expected: 30 columns matching sql/schema.sql exactly
SELECT
    TABLE_NAME,
    ORDINAL_POSITION,
    COLUMN_NAME,
    COLUMN_TYPE,
    IS_NULLABLE,
    COLUMN_DEFAULT,
    COLUMN_KEY,
    EXTRA
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'BankSphereDB'
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- TC-META-03: Verify all named constraints (6 PK, 4 FK, 2 UNIQUE, 2 CHECK)
-- Expected: 14 constraints total
SELECT
    TABLE_NAME,
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'BankSphereDB'
ORDER BY TABLE_NAME, CONSTRAINT_TYPE, CONSTRAINT_NAME;

-- TC-META-04: Verify all 4 foreign-key references & confirm RelatedAccountID has NO FK
-- Expected: Exactly 4 rows (Account.CustomerID, Card.AccountID,
--           FraudFlag.TransactionID, Transaction.AccountID)
SELECT
    TABLE_NAME,
    COLUMN_NAME,
    CONSTRAINT_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'BankSphereDB'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, COLUMN_NAME;

-- ============================================================================
-- SECTION 2: BEFORE-TEST BASELINE, ORPHAN CHECK & RECONCILIATION (READ-ONLY)
-- ============================================================================

-- Capture actual before-test row counts in session variables for dynamic comparison
SET @before_customer    = (SELECT COUNT(*) FROM Customer);
SET @before_branch      = (SELECT COUNT(*) FROM Branch);
SET @before_account     = (SELECT COUNT(*) FROM Account);
SET @before_transaction = (SELECT COUNT(*) FROM `Transaction`);
SET @before_card        = (SELECT COUNT(*) FROM Card);
SET @before_fraudflag   = (SELECT COUNT(*) FROM FraudFlag);

-- TC-DATA-01: Before-test row counts (separating minimum >= 10 from seed expectation)
-- Expected: MinRequired = 10 for all tables; ExpectedSeedCount matches sample_data.sql
SELECT 'BEFORE' AS Phase, 'Customer'    AS TableName, @before_customer    AS RecordCount, 10 AS MinRequired, (@before_customer    >= 10) AS MeetsMin10, 10 AS ExpectedSeedCount, (@before_customer    = 10) AS MatchesSeedCount
UNION ALL
SELECT 'BEFORE',          'Branch',                   @before_branch,                     10,                (@before_branch      >= 10),               10,                      (@before_branch      = 10)
UNION ALL
SELECT 'BEFORE',          'Account',                  @before_account,                    10,                (@before_account     >= 10),               15,                      (@before_account     = 15)
UNION ALL
SELECT 'BEFORE',          'Transaction',              @before_transaction,                10,                (@before_transaction >= 10),               30,                      (@before_transaction = 30)
UNION ALL
SELECT 'BEFORE',          'Card',                     @before_card,                       10,                (@before_card        >= 10),               15,                      (@before_card        = 15)
UNION ALL
SELECT 'BEFORE',          'FraudFlag',                @before_fraudflag,                  10,                (@before_fraudflag   >= 10),               10,                      (@before_fraudflag   = 10);

-- TC-DATA-02: Orphan record checks across all 4 foreign-key relationships
-- Expected: OrphanCount = 0 for all 4 relationships
SELECT 'Account -> Customer'       AS Relationship, COUNT(*) AS OrphanCount
FROM Account a
LEFT JOIN Customer c ON c.CustomerID = a.CustomerID
WHERE c.CustomerID IS NULL
UNION ALL
SELECT 'Transaction -> Account',   COUNT(*)
FROM `Transaction` t
LEFT JOIN Account a ON a.AccountID = t.AccountID
WHERE a.AccountID IS NULL
UNION ALL
SELECT 'Card -> Account',          COUNT(*)
FROM Card cd
LEFT JOIN Account a ON a.AccountID = cd.AccountID
WHERE a.AccountID IS NULL
UNION ALL
SELECT 'FraudFlag -> Transaction', COUNT(*)
FROM FraudFlag ff
LEFT JOIN `Transaction` t ON t.TransactionID = ff.TransactionID
WHERE t.TransactionID IS NULL;

-- TC-DATA-03: Sample-data balance reconciliation check
-- Matches sql/sample_data.sql sign convention:
--   Deposit    : +Amount to AccountID
--   Withdrawal : -Amount from AccountID
--   Transfer   : -Amount from AccountID, +Amount to RelatedAccountID (distinct accounts)
-- Expected: BalanceDiff = 0.00 for all 15 accounts; SelfTransfers = 0
SELECT
    a.AccountID,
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
GROUP BY a.AccountID, a.Balance
ORDER BY a.AccountID;

-- ============================================================================
-- SECTION 2B: PREFLIGHT GATE (READ-ONLY)
-- ============================================================================
-- Verifies environment readiness before running mutating tests in Section 3.
-- If any check returns FAIL, do not rely on Section 3 results; resolve first.

SET @pf_fk_enabled   = (@@SESSION.foreign_key_checks = 1);
SET @pf_all_innodb   = ((SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA = 'BankSphereDB' AND ENGINE = 'InnoDB') = 6);
SET @pf_parents_ok   = (
    EXISTS (SELECT 1 FROM Customer      WHERE CustomerID    = 1)
    AND EXISTS (SELECT 1 FROM Branch    WHERE BranchID      = 1)
    AND EXISTS (SELECT 1 FROM Account   WHERE AccountID     = 1)
    AND EXISTS (SELECT 1 FROM Account   WHERE AccountID     = 2)
    AND EXISTS (SELECT 1 FROM `Transaction` WHERE TransactionID = 1)
    AND EXISTS (SELECT 1 FROM Card      WHERE CardID        = 1)
    AND EXISTS (SELECT 1 FROM FraudFlag WHERE FlagID        = 1)
);
SET @pf_no_dup_email = NOT EXISTS (
    SELECT Email FROM Customer GROUP BY Email HAVING COUNT(*) > 1
);
SET @pf_no_dup_nid   = NOT EXISTS (
    SELECT NationalID FROM Customer GROUP BY NationalID HAVING COUNT(*) > 1
);
SET @pf_no_self_xfer = ((SELECT COUNT(*) FROM `Transaction` WHERE AccountID = RelatedAccountID) = 0);
SET @pf_no_neg_coll  = (
    (SELECT COUNT(*) FROM Customer      WHERE CustomerID    <= -9000 OR CustomerID    = -99999)
    + (SELECT COUNT(*) FROM Branch      WHERE BranchID      <= -9000 OR BranchID      = -99999)
    + (SELECT COUNT(*) FROM Account     WHERE AccountID     <= -9000 OR AccountID     = -99999)
    + (SELECT COUNT(*) FROM `Transaction` WHERE TransactionID <= -9000 OR TransactionID = -99999)
    + (SELECT COUNT(*) FROM Card        WHERE CardID        <= -9000 OR CardID        = -99999)
    + (SELECT COUNT(*) FROM FraudFlag   WHERE FlagID        <= -9000 OR FlagID        = -99999)
    = 0
);
SET @preflight_ok = (
    @pf_fk_enabled AND @pf_all_innodb AND @pf_parents_ok
    AND @pf_no_dup_email AND @pf_no_dup_nid AND @pf_no_self_xfer AND @pf_no_neg_coll
);

SELECT 'FK checks enabled (@@SESSION.foreign_key_checks = 1)' AS PreflightCheck, IF(@pf_fk_enabled,   'PASS', 'FAIL') AS Status
UNION ALL
SELECT 'All 6 tables use InnoDB storage engine',                              IF(@pf_all_innodb,   'PASS', 'FAIL')
UNION ALL
SELECT 'Required parent/baseline IDs exist (1, 2)',                           IF(@pf_parents_ok,   'PASS', 'FAIL')
UNION ALL
SELECT 'No duplicate Customer.Email values exist',                            IF(@pf_no_dup_email, 'PASS', 'FAIL')
UNION ALL
SELECT 'No duplicate Customer.NationalID values exist',                       IF(@pf_no_dup_nid,   'PASS', 'FAIL')
UNION ALL
SELECT 'No self-transfer rows (AccountID = RelatedAccountID)',                IF(@pf_no_self_xfer, 'PASS', 'FAIL')
UNION ALL
SELECT 'No collisions in negative test ID range (<= -9000 / -99999)',         IF(@pf_no_neg_coll,  'PASS', 'FAIL')
UNION ALL
SELECT 'OVERALL PREFLIGHT GATE',                                              IF(@preflight_ok,    'PASS — safe to run Section 3', 'STOP — resolve FAIL above before Section 3');

-- Guard note: The statement below intentionally raises an error (Error 1142/1222
-- or custom diagnostic via division/select) when @preflight_ok = 0? No — raising
-- a synthetic error would confuse expected-error parsing with --force. Instead,
-- run preflight first if automating; or inspect OVERALL PREFLIGHT GATE above.

-- ============================================================================
-- SECTION 3: TRANSACTIONAL CONSTRAINT TESTS (ROLLED BACK AT END)
-- ============================================================================
-- Run with mysql --force so expected constraint errors do not stop execution.
-- Every valid insert below uses negative IDs (-9001 to -9009) to avoid
-- advancing AUTO_INCREMENT counters, and is undone by ROLLBACK at the end.

START TRANSACTION;

-- ----------------------------------------------------------------------------
-- 3A. Primary Key Uniqueness Tests (all 6 tables)
-- ----------------------------------------------------------------------------

-- TC-PK-01 [EXPECTED ERROR 1062]: Duplicate Customer.CustomerID = 1
SELECT 'TC-PK-01 [EXPECTED ERROR 1062]: Duplicate Customer PK' AS TestCase;
INSERT INTO Customer (CustomerID, FirstName, LastName, Email, NationalID)
VALUES (1, 'Test', 'DupPK', 'tc.pk01@example.com', 'IND-TEST-PK01');

-- TC-PK-02 [EXPECTED ERROR 1062]: Duplicate Branch.BranchID = 1
SELECT 'TC-PK-02 [EXPECTED ERROR 1062]: Duplicate Branch PK' AS TestCase;
INSERT INTO Branch (BranchID, BranchName, City)
VALUES (1, 'Test Duplicate Branch', 'Mumbai');

-- TC-PK-03 [EXPECTED ERROR 1062]: Duplicate Account.AccountID = 1
SELECT 'TC-PK-03 [EXPECTED ERROR 1062]: Duplicate Account PK' AS TestCase;
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate, Status)
VALUES (1, 1, 'Savings', 100.00, '2026-01-01', 'Active');

-- TC-PK-04 [EXPECTED ERROR 1062]: Duplicate Transaction.TransactionID = 1
SELECT 'TC-PK-04 [EXPECTED ERROR 1062]: Duplicate Transaction PK' AS TestCase;
INSERT INTO `Transaction` (TransactionID, AccountID, TransactionType, Amount, TransactionDate, RelatedAccountID)
VALUES (1, 1, 'Deposit', 100.00, '2026-01-01 10:00:00', NULL);

-- TC-PK-05 [EXPECTED ERROR 1062]: Duplicate Card.CardID = 1
SELECT 'TC-PK-05 [EXPECTED ERROR 1062]: Duplicate Card PK' AS TestCase;
INSERT INTO Card (CardID, AccountID, CardNumberMasked, ExpiryDate, Status)
VALUES (1, 1, '****-****-****-9001', '2029-12-31', 'Active');

-- TC-PK-06 [EXPECTED ERROR 1062]: Duplicate FraudFlag.FlagID = 1
SELECT 'TC-PK-06 [EXPECTED ERROR 1062]: Duplicate FraudFlag PK' AS TestCase;
INSERT INTO FraudFlag (FlagID, TransactionID, Reason, FlaggedOn, Reviewed)
VALUES (1, 1, 'Duplicate PK test flag', '2026-01-01 10:05:00', FALSE);

-- ----------------------------------------------------------------------------
-- 3B. UNIQUE Constraint Tests (Customer.Email, Customer.NationalID)
-- ----------------------------------------------------------------------------

-- TC-UQ-01 [EXPECT PASS]: Valid Customer with unique Email and NationalID
SELECT 'TC-UQ-01 [EXPECT PASS]: Valid unique Customer (ID -9001)' AS TestCase;
INSERT INTO Customer (CustomerID, FirstName, LastName, Email, NationalID)
VALUES (-9001, 'Test', 'Unique', 'tc.uq01@example.com', 'IND-TEST-UQ01');

-- TC-UQ-02 [EXPECTED ERROR 1062]: Duplicate Customer.Email (uq_customer_email)
SELECT 'TC-UQ-02 [EXPECTED ERROR 1062]: Duplicate Customer.Email' AS TestCase;
INSERT INTO Customer (CustomerID, FirstName, LastName, Email, NationalID)
VALUES (-9002, 'Test', 'DupEmail', 'aarav.sharma@example.com', 'IND-TEST-UQ02');

-- TC-UQ-03 [EXPECTED ERROR 1062]: Duplicate Customer.NationalID (uq_customer_national_id)
SELECT 'TC-UQ-03 [EXPECTED ERROR 1062]: Duplicate Customer.NationalID' AS TestCase;
INSERT INTO Customer (CustomerID, FirstName, LastName, Email, NationalID)
VALUES (-9003, 'Test', 'DupNID', 'tc.uq03@example.com', 'IND-BSP-10001');

-- ----------------------------------------------------------------------------
-- 3C. CHECK Constraint Tests — Account.Balance (Balance >= 0)
-- ----------------------------------------------------------------------------

-- TC-CHK-BAL-01 [EXPECT PASS]: Valid positive balance
SELECT 'TC-CHK-BAL-01 [EXPECT PASS]: Positive Account.Balance (ID -9001)' AS TestCase;
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate, Status)
VALUES (-9001, 1, 'Savings', 1500.50, '2026-01-10', 'Active');

-- TC-CHK-BAL-02 [EXPECT PASS]: Valid boundary zero balance
SELECT 'TC-CHK-BAL-02 [EXPECT PASS]: Zero Account.Balance boundary (ID -9002)' AS TestCase;
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate, Status)
VALUES (-9002, 1, 'Checking', 0.00, '2026-01-10', 'Active');

-- TC-CHK-BAL-03 [EXPECTED ERROR 3819]: Invalid negative balance
SELECT 'TC-CHK-BAL-03 [EXPECTED ERROR 3819]: Negative Account.Balance' AS TestCase;
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate, Status)
VALUES (-9003, 1, 'Savings', -0.01, '2026-01-10', 'Active');

-- ----------------------------------------------------------------------------
-- 3D. CHECK Constraint Tests — Transaction.Amount (Amount > 0)
-- ----------------------------------------------------------------------------

-- TC-CHK-AMT-01 [EXPECT PASS]: Valid positive transaction amount
SELECT 'TC-CHK-AMT-01 [EXPECT PASS]: Positive Transaction.Amount (ID -9001)' AS TestCase;
INSERT INTO `Transaction` (TransactionID, AccountID, TransactionType, Amount, TransactionDate, RelatedAccountID)
VALUES (-9001, 1, 'Deposit', 250.00, '2026-01-10 10:00:00', NULL);

-- TC-CHK-AMT-02 [EXPECTED ERROR 3819]: Invalid zero transaction amount
SELECT 'TC-CHK-AMT-02 [EXPECTED ERROR 3819]: Zero Transaction.Amount' AS TestCase;
INSERT INTO `Transaction` (TransactionID, AccountID, TransactionType, Amount, TransactionDate, RelatedAccountID)
VALUES (-9002, 1, 'Deposit', 0.00, '2026-01-10 10:05:00', NULL);

-- TC-CHK-AMT-03 [EXPECTED ERROR 3819]: Invalid negative transaction amount
SELECT 'TC-CHK-AMT-03 [EXPECTED ERROR 3819]: Negative Transaction.Amount' AS TestCase;
INSERT INTO `Transaction` (TransactionID, AccountID, TransactionType, Amount, TransactionDate, RelatedAccountID)
VALUES (-9003, 1, 'Withdrawal', -100.00, '2026-01-10 10:10:00', NULL);

-- ----------------------------------------------------------------------------
-- 3E. Foreign-Key Tests (all 4 relationships: valid + nonexistent parent)
-- ----------------------------------------------------------------------------

-- TC-FK-01 [EXPECT PASS]: Account.CustomerID -> existing Customer (1)
SELECT 'TC-FK-01 [EXPECT PASS]: Valid Account.CustomerID (ID -9004)' AS TestCase;
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate, Status)
VALUES (-9004, 1, 'Savings', 500.00, '2026-01-10', 'Active');

-- TC-FK-02 [EXPECTED ERROR 1452]: Account.CustomerID -> nonexistent Customer (-99999)
SELECT 'TC-FK-02 [EXPECTED ERROR 1452]: Nonexistent Account.CustomerID' AS TestCase;
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate, Status)
VALUES (-9005, -99999, 'Savings', 500.00, '2026-01-10', 'Active');

-- TC-FK-03 [EXPECT PASS]: Transaction.AccountID -> existing Account (1)
SELECT 'TC-FK-03 [EXPECT PASS]: Valid Transaction.AccountID (ID -9004)' AS TestCase;
INSERT INTO `Transaction` (TransactionID, AccountID, TransactionType, Amount, TransactionDate, RelatedAccountID)
VALUES (-9004, 1, 'Transfer', 100.00, '2026-01-10 11:00:00', 2);

-- TC-FK-04 [EXPECTED ERROR 1452]: Transaction.AccountID -> nonexistent Account (-99999)
SELECT 'TC-FK-04 [EXPECTED ERROR 1452]: Nonexistent Transaction.AccountID' AS TestCase;
INSERT INTO `Transaction` (TransactionID, AccountID, TransactionType, Amount, TransactionDate, RelatedAccountID)
VALUES (-9005, -99999, 'Deposit', 100.00, '2026-01-10 11:05:00', NULL);

-- TC-FK-05 [EXPECT PASS]: Card.AccountID -> existing Account (1)
SELECT 'TC-FK-05 [EXPECT PASS]: Valid Card.AccountID (ID -9001)' AS TestCase;
INSERT INTO Card (CardID, AccountID, CardNumberMasked, ExpiryDate, Status)
VALUES (-9001, 1, '****-****-****-9005', '2029-12-31', 'Active');

-- TC-FK-06 [EXPECTED ERROR 1452]: Card.AccountID -> nonexistent Account (-99999)
SELECT 'TC-FK-06 [EXPECTED ERROR 1452]: Nonexistent Card.AccountID' AS TestCase;
INSERT INTO Card (CardID, AccountID, CardNumberMasked, ExpiryDate, Status)
VALUES (-9002, -99999, '****-****-****-9006', '2029-12-31', 'Active');

-- TC-FK-07 [EXPECT PASS]: FraudFlag.TransactionID -> existing Transaction (1)
SELECT 'TC-FK-07 [EXPECT PASS]: Valid FraudFlag.TransactionID (ID -9001)' AS TestCase;
INSERT INTO FraudFlag (FlagID, TransactionID, Reason, FlaggedOn, Reviewed)
VALUES (-9001, 1, 'Valid FK test fraud flag', '2026-01-10 11:10:00', FALSE);

-- TC-FK-08 [EXPECTED ERROR 1452]: FraudFlag.TransactionID -> nonexistent Transaction (-99999)
SELECT 'TC-FK-08 [EXPECTED ERROR 1452]: Nonexistent FraudFlag.TransactionID' AS TestCase;
INSERT INTO FraudFlag (FlagID, TransactionID, Reason, FlaggedOn, Reviewed)
VALUES (-9002, -99999, 'Invalid FK test fraud flag', '2026-01-10 11:15:00', FALSE);

-- ----------------------------------------------------------------------------
-- 3F. DEFAULT Value & Explicit Override Tests
-- Note: DEFAULT alone does NOT restrict other non-null values (no ENUM/CHECK
--       exists on Account.Status or FraudFlag.Reviewed).
-- ----------------------------------------------------------------------------

-- TC-DEF-01 [EXPECT PASS]: Omit Account.Status -> defaults to 'Active'
SELECT 'TC-DEF-01 [EXPECT PASS]: Omit Account.Status -> expect Active' AS TestCase;
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate)
VALUES (-9006, 1, 'Savings', 250.00, '2026-01-10');
SELECT AccountID, Status, (Status = 'Active') AS DefaultMatched
FROM Account
WHERE AccountID = -9006;

-- TC-DEF-02 [EXPECT PASS]: Explicit override Account.Status = 'Suspended'
SELECT 'TC-DEF-02 [EXPECT PASS]: Explicit override Account.Status = Suspended' AS TestCase;
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate, Status)
VALUES (-9007, 1, 'Savings', 250.00, '2026-01-10', 'Suspended');
SELECT AccountID, Status
FROM Account
WHERE AccountID = -9007;

-- TC-DEF-03 [EXPECTED ERROR 1048]: Explicit NULL on Account.Status (prohibited by NOT NULL)
SELECT 'TC-DEF-03 [EXPECTED ERROR 1048]: Account.Status = NULL' AS TestCase;
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate, Status)
VALUES (-9008, 1, 'Savings', 250.00, '2026-01-10', NULL);

-- TC-DEF-04 [EXPECT PASS]: Omit FraudFlag.Reviewed -> defaults to FALSE (0)
SELECT 'TC-DEF-04 [EXPECT PASS]: Omit FraudFlag.Reviewed -> expect 0 (FALSE)' AS TestCase;
INSERT INTO FraudFlag (FlagID, TransactionID, Reason, FlaggedOn)
VALUES (-9003, 1, 'Default Reviewed test flag', '2026-01-10 12:00:00');
SELECT FlagID, Reviewed, (Reviewed = FALSE) AS DefaultMatched
FROM FraudFlag
WHERE FlagID = -9003;

-- TC-DEF-05 [EXPECT PASS]: Explicit override FraudFlag.Reviewed = TRUE (1)
SELECT 'TC-DEF-05 [EXPECT PASS]: Explicit override FraudFlag.Reviewed = TRUE' AS TestCase;
INSERT INTO FraudFlag (FlagID, TransactionID, Reason, FlaggedOn, Reviewed)
VALUES (-9004, 1, 'Override Reviewed TRUE test flag', '2026-01-10 12:05:00', TRUE);
SELECT FlagID, Reviewed
FROM FraudFlag
WHERE FlagID = -9004;

-- TC-DEF-06 [EXPECTED ERROR 1048]: Explicit NULL on FraudFlag.Reviewed (prohibited by NOT NULL)
SELECT 'TC-DEF-06 [EXPECTED ERROR 1048]: FraudFlag.Reviewed = NULL' AS TestCase;
INSERT INTO FraudFlag (FlagID, TransactionID, Reason, FlaggedOn, Reviewed)
VALUES (-9005, 1, 'NULL Reviewed test flag', '2026-01-10 12:10:00', NULL);

-- ----------------------------------------------------------------------------
-- 3G. Mandatory NOT NULL & Optional NULL Tests
-- ----------------------------------------------------------------------------

-- TC-NN-01 [EXPECTED ERROR 1048]: Customer.FirstName = NULL
SELECT 'TC-NN-01 [EXPECTED ERROR 1048]: Customer.FirstName = NULL' AS TestCase;
INSERT INTO Customer (CustomerID, FirstName, LastName, Email, NationalID)
VALUES (-9004, NULL, 'NullFirst', 'tc.nn01@example.com', 'IND-TEST-NN01');

-- TC-NN-02 [EXPECTED ERROR 1048]: Branch.City = NULL
SELECT 'TC-NN-02 [EXPECTED ERROR 1048]: Branch.City = NULL' AS TestCase;
INSERT INTO Branch (BranchID, BranchName, City)
VALUES (-9001, 'Null City Test Branch', NULL);

-- TC-NN-03 [EXPECTED ERROR 1048]: Account.CustomerID = NULL
SELECT 'TC-NN-03 [EXPECTED ERROR 1048]: Account.CustomerID = NULL' AS TestCase;
INSERT INTO Account (AccountID, CustomerID, AccountType, Balance, OpenedDate, Status)
VALUES (-9009, NULL, 'Savings', 100.00, '2026-01-10', 'Active');

-- TC-NN-04 [EXPECTED ERROR 1048]: Transaction.Amount = NULL
SELECT 'TC-NN-04 [EXPECTED ERROR 1048]: Transaction.Amount = NULL' AS TestCase;
INSERT INTO `Transaction` (TransactionID, AccountID, TransactionType, Amount, TransactionDate, RelatedAccountID)
VALUES (-9006, 1, 'Deposit', NULL, '2026-01-10 12:30:00', NULL);

-- TC-NN-05 [EXPECTED ERROR 1048]: Card.CardNumberMasked = NULL
SELECT 'TC-NN-05 [EXPECTED ERROR 1048]: Card.CardNumberMasked = NULL' AS TestCase;
INSERT INTO Card (CardID, AccountID, CardNumberMasked, ExpiryDate, Status)
VALUES (-9003, 1, NULL, '2029-12-31', 'Active');

-- TC-NN-06 [EXPECTED ERROR 1048]: FraudFlag.Reason = NULL
SELECT 'TC-NN-06 [EXPECTED ERROR 1048]: FraudFlag.Reason = NULL' AS TestCase;
INSERT INTO FraudFlag (FlagID, TransactionID, Reason, FlaggedOn, Reviewed)
VALUES (-9006, 1, NULL, '2026-01-10 12:35:00', FALSE);

-- TC-NN-07 [EXPECT PASS]: Transaction.RelatedAccountID = NULL (optional column, no FK)
SELECT 'TC-NN-07 [EXPECT PASS]: Optional Transaction.RelatedAccountID = NULL (ID -9007)' AS TestCase;
INSERT INTO `Transaction` (TransactionID, AccountID, TransactionType, Amount, TransactionDate, RelatedAccountID)
VALUES (-9007, 1, 'Deposit', 75.00, '2026-01-10 12:40:00', NULL);

-- Revert all transactional test writes so sample data remains completely intact
ROLLBACK;

-- ============================================================================
-- SECTION 4: AFTER-TEST VERIFICATION (READ-ONLY)
-- ============================================================================

-- TC-POST-01: Dynamic comparison of after-test vs. captured before-test counts
-- Expected: Unchanged = 1 for all 6 tables
SELECT 'AFTER' AS Phase, 'Customer'    AS TableName, @before_customer    AS BeforeCount, COUNT(*) AS AfterCount, (COUNT(*) = @before_customer)    AS Unchanged FROM Customer
UNION ALL
SELECT 'AFTER',          'Branch',                   @before_branch,                     COUNT(*),                (COUNT(*) = @before_branch)                  FROM Branch
UNION ALL
SELECT 'AFTER',          'Account',                  @before_account,                    COUNT(*),                (COUNT(*) = @before_account)                 FROM Account
UNION ALL
SELECT 'AFTER',          'Transaction',              @before_transaction,                COUNT(*),                (COUNT(*) = @before_transaction)             FROM `Transaction`
UNION ALL
SELECT 'AFTER',          'Card',                     @before_card,                       COUNT(*),                (COUNT(*) = @before_card)                    FROM Card
UNION ALL
SELECT 'AFTER',          'FraudFlag',                @before_fraudflag,                  COUNT(*),                (COUNT(*) = @before_fraudflag)               FROM FraudFlag;

-- TC-POST-02: Confirm zero negative test records (ID <= -9000) persisted after ROLLBACK
-- Expected: RemainingTestRows = 0 for every table
SELECT 'Customer'    AS TableName, COUNT(*) AS RemainingTestRows FROM Customer      WHERE CustomerID    <= -9000
UNION ALL
SELECT 'Branch',                   COUNT(*)                      FROM Branch        WHERE BranchID      <= -9000
UNION ALL
SELECT 'Account',                  COUNT(*)                      FROM Account       WHERE AccountID     <= -9000
UNION ALL
SELECT 'Transaction',              COUNT(*)                      FROM `Transaction` WHERE TransactionID <= -9000
UNION ALL
SELECT 'Card',                     COUNT(*)                      FROM Card          WHERE CardID        <= -9000
UNION ALL
SELECT 'FraudFlag',                COUNT(*)                      FROM FraudFlag     WHERE FlagID        <= -9000;
