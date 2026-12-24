# BankSphere — Sprint 1 Schema Validation Matrix

**Project:** BankSphere — Digital Banking Platform  
**Training Program:** Hexaware Mavericks Python Foundation Training (Incremental Capstone)  
**Sprint:** Sprint 1 — Database Development  
**Task:** S1-T5 — Verify the Schema (`BS-5`)  
**Script:** [verify_schema.sql](../sql/verify_schema.sql)  
**Execution Evidence:** [sprint1_test_output.txt](sprint1_test_output.txt)  
**Database:** `BankSphereDB` (MySQL 8.0+ / MySQL 9.6, macOS ARM64)  

> **Status:** **PASSED (45 / 45 test cases verified)** — Live execution completed against `BankSphereDB`. Full output captured in [sprint1_test_output.txt](sprint1_test_output.txt).

---

## 1. Execution Summary

| Metric | Verified Result |
| :--- | :--- |
| Total test cases | **45** |
| Passed test cases | **45 / 45** |
| Expected constraint errors triggered | **23** (`1048`: 8, `1062`: 8, `1452`: 4, `3819`: 3) |
| Unexpected SQL errors | **0** |
| Overall preflight gate | **PASS — safe to run Section 3** (all 7 checks `PASS`) |
| Transaction rollback | **Successful** (`ROLLBACK` reverted all mutating test writes) |
| Sample records preserved | **90 / 90** (`Customer=10`, `Branch=10`, `Account=15`, `Transaction=30`, `Card=15`, `FraudFlag=10`) |
| Remaining temporary test rows (`ID <= -9000`) | **0** across all 6 tables |
| Balance reconciliation | **15 / 15 accounts** matched (`BalanceDiff = 0.00`) |

### Execution Procedure Used
```bash
mysql --force --table -u root -p < /Users/apple/Projects/BankSphere/sql/verify_schema.sql
```

- **Preflight gate (Section 2B):** All 7 checks returned `PASS` (`@@SESSION.foreign_key_checks = 1`, `InnoDB` on all 6 tables, parent/baseline IDs `1` and `2` present, zero duplicate `Email`/`NationalID`, zero self-transfers, zero collisions in `<= -9000` / `-99999`).
- **Dynamic before/after counts:** Captured in `@before_*` session variables and verified `Unchanged = 1` for all 6 tables after `ROLLBACK`.
- **Negative test IDs:** Explicit signed `INT` negative IDs (`-9001` to `-9009`, nonexistent parent `-99999`) avoided unnecessarily advancing InnoDB `AUTO_INCREMENT` counters.

---

## 2. Test-Case Matrix (45 Test Cases)

### 2.1 Metadata & Baseline Checks (Read-Only)

| Test ID | Category | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :--- |
| `TC-META-01` | Metadata | Verify all 6 tables exist in `BankSphereDB` with `InnoDB` and `utf8mb4` | 6 rows: `Account`, `Branch`, `Card`, `Customer`, `FraudFlag`, `Transaction` | **PASS** — 6 tables confirmed, all `InnoDB`, `utf8mb4_0900_ai_ci` |
| `TC-META-02` | Metadata | Verify all column names, types, nullability, defaults, PKs, and `AUTO_INCREMENT` | 30 columns matching `sql/schema.sql` exactly | **PASS** — 30 columns match exactly (`FraudFlag.Reviewed` reported as `tinyint(1)`, default `0`; `Account.Status` default `Active`; `RelatedAccountID` `IS_NULLABLE = YES`) |
| `TC-META-03` | Metadata | Verify named constraints in `information_schema.TABLE_CONSTRAINTS` | 14 constraints (6 PK, 4 FK, 2 `UNIQUE`, 2 `CHECK`) | **PASS** — all 14 constraints present with exact names |
| `TC-META-04` | Metadata | Verify FK mappings in `KEY_COLUMN_USAGE` and confirm `RelatedAccountID` has no FK | Exactly 4 FK rows; `Transaction.RelatedAccountID` absent | **PASS** — exactly 4 FK rows returned; `RelatedAccountID` has no FK |
| `TC-DATA-01` | Baseline | Capture actual before-test counts into session variables; check `MinRequired` (`10`) separately from `ExpectedSeedCount` (`10, 10, 15, 30, 15, 10`) | `MeetsMin10 = 1` and `MatchesSeedCount = 1` for all 6 tables | **PASS** — `Customer=10`, `Branch=10`, `Account=15`, `Transaction=30`, `Card=15`, `FraudFlag=10`; all `MeetsMin10 = 1`, `MatchesSeedCount = 1` |
| `TC-DATA-02` | Integrity | Orphan record check across all 4 FK relationships | `OrphanCount = 0` for all 4 relationships | **PASS** — `OrphanCount = 0` on all 4 relationships |
| `TC-DATA-03` | Integrity | Balance reconciliation using `sample_data.sql` sign convention (`Deposit`: `+AccountID`; `Withdrawal`: `-AccountID`; `Transfer`: `-AccountID`, `+RelatedAccountID`) | `BalanceDiff = 0.00` for every account | **PASS** — `BalanceDiff = 0.00` on all 15 accounts (`1`–`15`) |

### 2.2 Primary Key Uniqueness (`PRIMARY KEY`)

| Test ID | Table | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :--- |
| `TC-PK-01` | `Customer` | Insert duplicate `CustomerID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | **PASS** — `ERROR 1062 (23000)`: `customer.PRIMARY` |
| `TC-PK-02` | `Branch` | Insert duplicate `BranchID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | **PASS** — `ERROR 1062 (23000)`: `branch.PRIMARY` |
| `TC-PK-03` | `Account` | Insert duplicate `AccountID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | **PASS** — `ERROR 1062 (23000)`: `account.PRIMARY` |
| `TC-PK-04` | `` `Transaction` `` | Insert duplicate `TransactionID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | **PASS** — `ERROR 1062 (23000)`: `transaction.PRIMARY` |
| `TC-PK-05` | `Card` | Insert duplicate `CardID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | **PASS** — `ERROR 1062 (23000)`: `card.PRIMARY` |
| `TC-PK-06` | `FraudFlag` | Insert duplicate `FlagID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | **PASS** — `ERROR 1062 (23000)`: `fraudflag.PRIMARY` |

### 2.3 Unique Constraints (`Customer.Email`, `Customer.NationalID`)

| Test ID | Constraint | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :--- |
| `TC-UQ-01` | Both | Insert `Customer` (`-9001`) with unique `Email` and `NationalID` | **`[EXPECT PASS]`** (1 row inserted, rolled back) | **PASS** — inserted without error (rolled back) |
| `TC-UQ-02` | `uq_customer_email` | Insert `Customer` (`-9002`) with existing `Email` (`aarav.sharma@example.com`) | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | **PASS** — `ERROR 1062 (23000)`: `customer.uq_customer_email` |
| `TC-UQ-03` | `uq_customer_national_id` | Insert `Customer` (`-9003`) with existing `NationalID` (`IND-BSP-10001`) | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | **PASS** — `ERROR 1062 (23000)`: `customer.uq_customer_national_id` |

### 2.4 `CHECK` Constraints (`Account.Balance`, `Transaction.Amount`)

| Test ID | Constraint | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :--- |
| `TC-CHK-BAL-01` | `chk_account_balance_non_negative` | Insert `Account` (`-9001`) with `Balance = 1500.50` | **`[EXPECT PASS]`** (1 row inserted, rolled back) | **PASS** — inserted without error (rolled back) |
| `TC-CHK-BAL-02` | `chk_account_balance_non_negative` | Insert `Account` (`-9002`) with boundary `Balance = 0.00` | **`[EXPECT PASS]`** (1 row inserted, rolled back) | **PASS** — inserted without error (rolled back) |
| `TC-CHK-BAL-03` | `chk_account_balance_non_negative` | Insert `Account` (`-9003`) with negative `Balance = -0.01` | **`[EXPECTED ERROR 3819]`** (Check constraint violated) | **PASS** — `ERROR 3819 (HY000)`: `chk_account_balance_non_negative` |
| `TC-CHK-AMT-01` | `chk_transaction_amount_positive` | Insert `Transaction` (`-9001`) with `Amount = 250.00` | **`[EXPECT PASS]`** (1 row inserted, rolled back) | **PASS** — inserted without error (rolled back) |
| `TC-CHK-AMT-02` | `chk_transaction_amount_positive` | Insert `Transaction` (`-9002`) with zero `Amount = 0.00` | **`[EXPECTED ERROR 3819]`** (Check constraint violated) | **PASS** — `ERROR 3819 (HY000)`: `chk_transaction_amount_positive` |
| `TC-CHK-AMT-03` | `chk_transaction_amount_positive` | Insert `Transaction` (`-9003`) with negative `Amount = -100.00` | **`[EXPECTED ERROR 3819]`** (Check constraint violated) | **PASS** — `ERROR 3819 (HY000)`: `chk_transaction_amount_positive` |

### 2.5 Foreign-Key Relationships (All 4 FKs)

| Test ID | Constraint | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :--- |
| `TC-FK-01` | `fk_account_customer` | Insert `Account` (`-9004`) with valid `CustomerID = 1` | **`[EXPECT PASS]`** | **PASS** — inserted without error (rolled back) |
| `TC-FK-02` | `fk_account_customer` | Insert `Account` (`-9005`) with nonexistent `CustomerID = -99999` | **`[EXPECTED ERROR 1452]`** (FK constraint fails) | **PASS** — `ERROR 1452 (23000)`: `fk_account_customer` |
| `TC-FK-03` | `fk_transaction_account` | Insert `Transaction` (`-9004`) with valid `AccountID = 1` | **`[EXPECT PASS]`** | **PASS** — inserted without error (rolled back) |
| `TC-FK-04` | `fk_transaction_account` | Insert `Transaction` (`-9005`) with nonexistent `AccountID = -99999` | **`[EXPECTED ERROR 1452]`** (FK constraint fails) | **PASS** — `ERROR 1452 (23000)`: `fk_transaction_account` |
| `TC-FK-05` | `fk_card_account` | Insert `Card` (`-9001`) with valid `AccountID = 1` | **`[EXPECT PASS]`** | **PASS** — inserted without error (rolled back) |
| `TC-FK-06` | `fk_card_account` | Insert `Card` (`-9002`) with nonexistent `AccountID = -99999` | **`[EXPECTED ERROR 1452]`** (FK constraint fails) | **PASS** — `ERROR 1452 (23000)`: `fk_card_account` |
| `TC-FK-07` | `fk_fraudflag_transaction` | Insert `FraudFlag` (`-9001`) with valid `TransactionID = 1` | **`[EXPECT PASS]`** | **PASS** — inserted without error (rolled back) |
| `TC-FK-08` | `fk_fraudflag_transaction` | Insert `FraudFlag` (`-9002`) with nonexistent `TransactionID = -99999` | **`[EXPECTED ERROR 1452]`** (FK constraint fails) | **PASS** — `ERROR 1452 (23000)`: `fk_fraudflag_transaction` |

### 2.6 `DEFAULT` Values & Overrides

| Test ID | Column | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :--- |
| `TC-DEF-01` | `Account.Status` | Omit `Status` on `Account` (`-9006`) and `SELECT` | **`[EXPECT PASS]`**; `Status = 'Active'` (`DefaultMatched = 1`) | **PASS** — `Status = 'Active'`, `DefaultMatched = 1` |
| `TC-DEF-02` | `Account.Status` | Explicitly supply `'Suspended'` on `Account` (`-9007`) | **`[EXPECT PASS]`** (no ENUM/CHECK restricts `Status`) | **PASS** — `Status = 'Suspended'` |
| `TC-DEF-03` | `Account.Status` | Explicitly supply `NULL` on `Account` (`-9008`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | **PASS** — `ERROR 1048 (23000)`: `Column 'Status' cannot be null` |
| `TC-DEF-04` | `FraudFlag.Reviewed` | Omit `Reviewed` on `FraudFlag` (`-9003`) and `SELECT` | **`[EXPECT PASS]`**; `Reviewed = 0` (`FALSE`, `DefaultMatched = 1`) | **PASS** — `Reviewed = 0`, `DefaultMatched = 1` |
| `TC-DEF-05` | `FraudFlag.Reviewed` | Explicitly supply `TRUE` on `FraudFlag` (`-9004`) | **`[EXPECT PASS]`**; `Reviewed = 1` (`TRUE`) | **PASS** — `Reviewed = 1` |
| `TC-DEF-06` | `FraudFlag.Reviewed` | Explicitly supply `NULL` on `FraudFlag` (`-9005`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | **PASS** — `ERROR 1048 (23000)`: `Column 'Reviewed' cannot be null` |

### 2.7 Mandatory `NOT NULL` & Optional `NULL`

| Test ID | Column | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :--- |
| `TC-NN-01` | `Customer.FirstName` | Insert `NULL` (`CustomerID = -9004`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | **PASS** — `ERROR 1048 (23000)`: `Column 'FirstName' cannot be null` |
| `TC-NN-02` | `Branch.City` | Insert `NULL` (`BranchID = -9001`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | **PASS** — `ERROR 1048 (23000)`: `Column 'City' cannot be null` |
| `TC-NN-03` | `Account.CustomerID` | Insert `NULL` (`AccountID = -9009`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | **PASS** — `ERROR 1048 (23000)`: `Column 'CustomerID' cannot be null` |
| `TC-NN-04` | `` `Transaction`.Amount `` | Insert `NULL` (`TransactionID = -9006`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | **PASS** — `ERROR 1048 (23000)`: `Column 'Amount' cannot be null` |
| `TC-NN-05` | `Card.CardNumberMasked` | Insert `NULL` (`CardID = -9003`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | **PASS** — `ERROR 1048 (23000)`: `Column 'CardNumberMasked' cannot be null` |
| `TC-NN-06` | `FraudFlag.Reason` | Insert `NULL` (`FlagID = -9006`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | **PASS** — `ERROR 1048 (23000)`: `Column 'Reason' cannot be null` |
| `TC-NN-07` | `` `Transaction`.RelatedAccountID `` | Insert `NULL` (`TransactionID = -9007`, optional column, no FK) | **`[EXPECT PASS]`** | **PASS** — inserted without error (rolled back) |

### 2.8 Post-Rollback Verification

| Test ID | Category | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :--- |
| `TC-POST-01` | Integrity | Dynamically compare after-test counts against captured `@before_*` session variables | `AfterCount = BeforeCount` (`Unchanged = 1`) for all 6 tables | **PASS** — `10/10`, `10/10`, `15/15`, `30/30`, `15/15`, `10/10` (`Unchanged = 1` for all 6) |
| `TC-POST-02` | Cleanup | Verify zero negative test rows (`ID <= -9000`) remain in any table | `RemainingTestRows = 0` for all 6 tables | **PASS** — `RemainingTestRows = 0` for all 6 tables |

---

## 3. Expected vs. Unexpected Error Summary

| Outcome | Error Code | SQLSTATE | Count | Triggered By |
| :---: | :---: | :---: | :---: | :--- |
| **Expected** | `1048` | `23000` | **8** | `TC-DEF-03`, `TC-DEF-06`, `TC-NN-01`–`TC-NN-06` |
| **Expected** | `1062` | `23000` | **8** | `TC-PK-01`–`TC-PK-06`, `TC-UQ-02`, `TC-UQ-03` |
| **Expected** | `1452` | `23000` | **4** | `TC-FK-02`, `TC-FK-04`, `TC-FK-06`, `TC-FK-08` |
| **Expected** | `3819` | `HY000` | **3** | `TC-CHK-BAL-03`, `TC-CHK-AMT-02`, `TC-CHK-AMT-03` |
| **Total Expected** | — | — | **23** | All 23 expected negative tests matched exact error code & constraint |
| **Unexpected** | Any other | — | **0** | None |

---

## 4. Sensitive Data & GitHub Safety Review

[sprint1_test_output.txt](sprint1_test_output.txt) was scanned before recommending it for GitHub:
- **Passwords / tokens / API keys:** `0` found (matches for `-p\S+` were strictly test IDs `-PK-01`–`-PK-06` and `-POST-01`/`-POST-02`).
- **Local filesystem paths / IP addresses:** `0` found.
- **Email addresses:** Only reserved `@example.com` fictional addresses.
- **Verdict:** **Safe to commit to GitHub** as Sprint 1 QA evidence.
