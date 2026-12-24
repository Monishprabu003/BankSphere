# BankSphere — Sprint 1 Schema Validation Matrix

**Project:** BankSphere — Digital Banking Platform  
**Training Program:** Hexaware Mavericks Python Foundation Training (Incremental Capstone)  
**Sprint:** Sprint 1 — Database Development  
**Task:** S1-T5 — Verify the Schema (`BS-5`)  
**Script:** [verify_schema.sql](../sql/verify_schema.sql)  
**Database:** `BankSphereDB` (MySQL 8.0+ / MySQL 9.6, macOS ARM64)  

> **Status:** All actual results are marked **Pending** until [verify_schema.sql](../sql/verify_schema.sql) is manually executed against the local MySQL instance.

---

## 1. Execution Procedure

Run the script with `--force` so intentional constraint-violation errors (`1062`, `3819`, `1452`, `1048`) do not halt execution of subsequent tests:

```bash
mysql --force --table -u root -p < /Users/apple/Projects/BankSphere/sql/verify_schema.sql
```

- **Preflight gate (Section 2B):** Verifies `@@SESSION.foreign_key_checks = 1`, `InnoDB` on all 6 tables, required parent/baseline IDs (`1`, `2`), no duplicate `Email`/`NationalID` values, no self-transfers (`AccountID = RelatedAccountID`), and no collisions with the negative test ID range (`<= -9000` / `-99999`).
- **Dynamic before/after counts:** Captures actual pre-test counts in session variables (`@before_customer`, `@before_branch`, `@before_account`, `@before_transaction`, `@before_card`, `@before_fraudflag`) and compares them dynamically in `TC-POST-01`.
- **Negative test IDs:** Valid/invalid mutating tests use explicit negative IDs (`-9001` to `-9009`, compatible with the signed `INT` primary keys in `schema.sql`) to avoid advancing InnoDB `AUTO_INCREMENT` counters. Nonexistent parent FK tests use `-99999`.
- **Safety:** All mutating tests execute inside `START TRANSACTION; ... ROLLBACK;` with foreign-key checks **enabled**. No `DROP`, `TRUNCATE`, `DELETE`, `ALTER TABLE`, or schema modifications are performed.

---

## 2. Test-Case Matrix (45 Test Cases)

### 2.1 Metadata & Baseline Checks (Read-Only)

| Test ID | Category | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :---: |
| `TC-META-01` | Metadata | Verify all 6 tables exist in `BankSphereDB` with `InnoDB` and `utf8mb4` | 6 rows: `Account`, `Branch`, `Card`, `Customer`, `FraudFlag`, `Transaction` | Pending |
| `TC-META-02` | Metadata | Verify all column names, types, nullability, defaults, PKs, and `AUTO_INCREMENT` | 30 columns matching `sql/schema.sql` exactly | Pending |
| `TC-META-03` | Metadata | Verify named constraints in `information_schema.TABLE_CONSTRAINTS` | 14 constraints (6 PK, 4 FK, 2 `UNIQUE`, 2 `CHECK`) | Pending |
| `TC-META-04` | Metadata | Verify FK mappings in `KEY_COLUMN_USAGE` and confirm `RelatedAccountID` has no FK | Exactly 4 FK rows; `Transaction.RelatedAccountID` absent | Pending |
| `TC-DATA-01` | Baseline | Capture actual before-test counts into session variables; check `MinRequired` (`10`) separately from `ExpectedSeedCount` (`10, 10, 15, 30, 15, 10`) | `MeetsMin10 = 1` and `MatchesSeedCount = 1` for all 6 tables | Pending |
| `TC-DATA-02` | Integrity | Orphan record check across all 4 FK relationships | `OrphanCount = 0` for all 4 relationships | Pending |
| `TC-DATA-03` | Integrity | Balance reconciliation using `sample_data.sql` sign convention (`Deposit`: `+AccountID`; `Withdrawal`: `-AccountID`; `Transfer`: `-AccountID`, `+RelatedAccountID`) | `BalanceDiff = 0.00` for every account | Pending |

### 2.2 Primary Key Uniqueness (`PRIMARY KEY`)

| Test ID | Table | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :---: |
| `TC-PK-01` | `Customer` | Insert duplicate `CustomerID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | Pending |
| `TC-PK-02` | `Branch` | Insert duplicate `BranchID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | Pending |
| `TC-PK-03` | `Account` | Insert duplicate `AccountID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | Pending |
| `TC-PK-04` | `` `Transaction` `` | Insert duplicate `TransactionID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | Pending |
| `TC-PK-05` | `Card` | Insert duplicate `CardID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | Pending |
| `TC-PK-06` | `FraudFlag` | Insert duplicate `FlagID = 1` | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | Pending |

### 2.3 Unique Constraints (`Customer.Email`, `Customer.NationalID`)

| Test ID | Constraint | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :---: |
| `TC-UQ-01` | Both | Insert `Customer` (`-9001`) with unique `Email` and `NationalID` | **`[EXPECT PASS]`** (1 row inserted, rolled back) | Pending |
| `TC-UQ-02` | `uq_customer_email` | Insert `Customer` (`-9002`) with existing `Email` (`aarav.sharma@example.com`) | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | Pending |
| `TC-UQ-03` | `uq_customer_national_id` | Insert `Customer` (`-9003`) with existing `NationalID` (`IND-BSP-10001`) | **`[EXPECTED ERROR 1062]`** (Duplicate entry) | Pending |

### 2.4 `CHECK` Constraints (`Account.Balance`, `Transaction.Amount`)

| Test ID | Constraint | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :---: |
| `TC-CHK-BAL-01` | `chk_account_balance_non_negative` | Insert `Account` (`-9001`) with `Balance = 1500.50` | **`[EXPECT PASS]`** (1 row inserted, rolled back) | Pending |
| `TC-CHK-BAL-02` | `chk_account_balance_non_negative` | Insert `Account` (`-9002`) with boundary `Balance = 0.00` | **`[EXPECT PASS]`** (1 row inserted, rolled back) | Pending |
| `TC-CHK-BAL-03` | `chk_account_balance_non_negative` | Insert `Account` (`-9003`) with negative `Balance = -0.01` | **`[EXPECTED ERROR 3819]`** (Check constraint violated) | Pending |
| `TC-CHK-AMT-01` | `chk_transaction_amount_positive` | Insert `Transaction` (`-9001`) with `Amount = 250.00` | **`[EXPECT PASS]`** (1 row inserted, rolled back) | Pending |
| `TC-CHK-AMT-02` | `chk_transaction_amount_positive` | Insert `Transaction` (`-9002`) with zero `Amount = 0.00` | **`[EXPECTED ERROR 3819]`** (Check constraint violated) | Pending |
| `TC-CHK-AMT-03` | `chk_transaction_amount_positive` | Insert `Transaction` (`-9003`) with negative `Amount = -100.00` | **`[EXPECTED ERROR 3819]`** (Check constraint violated) | Pending |

### 2.5 Foreign-Key Relationships (All 4 FKs)

| Test ID | Constraint | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :---: |
| `TC-FK-01` | `fk_account_customer` | Insert `Account` (`-9004`) with valid `CustomerID = 1` | **`[EXPECT PASS]`** | Pending |
| `TC-FK-02` | `fk_account_customer` | Insert `Account` (`-9005`) with nonexistent `CustomerID = -99999` | **`[EXPECTED ERROR 1452]`** (FK constraint fails) | Pending |
| `TC-FK-03` | `fk_transaction_account` | Insert `Transaction` (`-9004`) with valid `AccountID = 1` | **`[EXPECT PASS]`** | Pending |
| `TC-FK-04` | `fk_transaction_account` | Insert `Transaction` (`-9005`) with nonexistent `AccountID = -99999` | **`[EXPECTED ERROR 1452]`** (FK constraint fails) | Pending |
| `TC-FK-05` | `fk_card_account` | Insert `Card` (`-9001`) with valid `AccountID = 1` | **`[EXPECT PASS]`** | Pending |
| `TC-FK-06` | `fk_card_account` | Insert `Card` (`-9002`) with nonexistent `AccountID = -99999` | **`[EXPECTED ERROR 1452]`** (FK constraint fails) | Pending |
| `TC-FK-07` | `fk_fraudflag_transaction` | Insert `FraudFlag` (`-9001`) with valid `TransactionID = 1` | **`[EXPECT PASS]`** | Pending |
| `TC-FK-08` | `fk_fraudflag_transaction` | Insert `FraudFlag` (`-9002`) with nonexistent `TransactionID = -99999` | **`[EXPECTED ERROR 1452]`** (FK constraint fails) | Pending |

### 2.6 `DEFAULT` Values & Overrides

| Test ID | Column | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :---: |
| `TC-DEF-01` | `Account.Status` | Omit `Status` on `Account` (`-9006`) and `SELECT` | **`[EXPECT PASS]`**; `Status = 'Active'` (`DefaultMatched = 1`) | Pending |
| `TC-DEF-02` | `Account.Status` | Explicitly supply `'Suspended'` on `Account` (`-9007`) | **`[EXPECT PASS]`** (no ENUM/CHECK restricts `Status`) | Pending |
| `TC-DEF-03` | `Account.Status` | Explicitly supply `NULL` on `Account` (`-9008`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | Pending |
| `TC-DEF-04` | `FraudFlag.Reviewed` | Omit `Reviewed` on `FraudFlag` (`-9003`) and `SELECT` | **`[EXPECT PASS]`**; `Reviewed = 0` (`FALSE`, `DefaultMatched = 1`) | Pending |
| `TC-DEF-05` | `FraudFlag.Reviewed` | Explicitly supply `TRUE` on `FraudFlag` (`-9004`) | **`[EXPECT PASS]`**; `Reviewed = 1` (`TRUE`) | Pending |
| `TC-DEF-06` | `FraudFlag.Reviewed` | Explicitly supply `NULL` on `FraudFlag` (`-9005`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | Pending |

### 2.7 Mandatory `NOT NULL` & Optional `NULL`

| Test ID | Column | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :---: |
| `TC-NN-01` | `Customer.FirstName` | Insert `NULL` (`CustomerID = -9004`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | Pending |
| `TC-NN-02` | `Branch.City` | Insert `NULL` (`BranchID = -9001`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | Pending |
| `TC-NN-03` | `Account.CustomerID` | Insert `NULL` (`AccountID = -9009`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | Pending |
| `TC-NN-04` | `` `Transaction`.Amount `` | Insert `NULL` (`TransactionID = -9006`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | Pending |
| `TC-NN-05` | `Card.CardNumberMasked` | Insert `NULL` (`CardID = -9003`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | Pending |
| `TC-NN-06` | `FraudFlag.Reason` | Insert `NULL` (`FlagID = -9006`) | **`[EXPECTED ERROR 1048]`** (Column cannot be null) | Pending |
| `TC-NN-07` | `` `Transaction`.RelatedAccountID `` | Insert `NULL` (`TransactionID = -9007`, optional column, no FK) | **`[EXPECT PASS]`** | Pending |

### 2.8 Post-Rollback Verification

| Test ID | Category | Test Description | Expected Result | Actual Result |
| :--- | :--- | :--- | :--- | :---: |
| `TC-POST-01` | Integrity | Dynamically compare after-test counts against captured `@before_*` session variables | `AfterCount = BeforeCount` (`Unchanged = 1`) for all 6 tables | Pending |
| `TC-POST-02` | Cleanup | Verify zero negative test rows (`ID <= -9000`) remain in any table | `RemainingTestRows = 0` for all 6 tables | Pending |

---

## 3. Expected vs. Unexpected Error Classification

| Outcome | Error Code | SQLSTATE | Meaning | Triggered By |
| :---: | :---: | :---: | :--- | :--- |
| **Expected** | `1048` | `23000` | `Column '...' cannot be null` | `NOT NULL` violations (`TC-DEF-03/06`, `TC-NN-01`–`06`) |
| **Expected** | `1062` | `23000` | `Duplicate entry '...' for key '...'` | `PRIMARY KEY` & `UNIQUE` violations (`TC-PK-01`–`06`, `TC-UQ-02/03`) |
| **Expected** | `1452` | `23000` | `Cannot add or update a child row: a foreign key constraint fails` | Invalid parent IDs (`TC-FK-02/04/06/08`) |
| **Expected** | `3819` | `HY000` | `Check constraint '...' is violated.` | `Balance < 0` and `Amount <= 0` (`TC-CHK-BAL-03`, `TC-CHK-AMT-02/03`) |
| **Unexpected** | Any other | Any | e.g., `1064` syntax, `1146` missing table, `1054` unknown column, `1364` no default — or an expected error **not** raised | Treat as **FAIL** and investigate immediately |

---

## 4. Limitations & Assumptions

1. **`--force` flag required:** Plain MySQL batch scripts halt on the first error unless `--force` is supplied.
2. **Preflight gate limitation in plain SQL:** MySQL does not support top-level `IF`/`EXIT` control flow outside stored procedures (intentionally avoided to keep the database free of extra objects). Always verify `OVERALL PREFLIGHT GATE` shows `PASS` before trusting Section 3 results.
3. **Negative test IDs & `AUTO_INCREMENT`:** All six PKs are signed `INT`, so explicit negative IDs (`-9001`–`-9009`) avoid advancing InnoDB `AUTO_INCREMENT` counters during rollback testing.
4. **`DEFAULT` vs. domain restrictions:** `Account.Status` and `FraudFlag.Reviewed` use `DEFAULT` values without `ENUM` or `CHECK` restrictions, so any non-null value fitting the column type is validly accepted (`TC-DEF-02`, `TC-DEF-05`).
5. **No live execution yet:** Tests have been statically reviewed only; update the **Actual Result** column after running the script against MySQL 9.6.
