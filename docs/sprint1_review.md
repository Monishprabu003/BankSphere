# BankSphere — Sprint 1 Review Report

**Project:** BankSphere — Digital Banking Platform  
**Training Program:** Hexaware Mavericks Python Foundation Training (Incremental Capstone)  
**Sprint:** Sprint 1 — Database Development  
**Review Task:** S1-T6 — Sprint 1 Review (`BS-6`)  
**Status:** **Pending Final Manual Approval** *(BS-6 is NOT yet marked completed)*  
**Target RDBMS:** MySQL 8.0+ / MySQL 9.6 (`InnoDB`, `utf8mb4`)  

---

## 1. Sprint Overview & Objective

Sprint 1 focused on establishing the foundational project repository and designing, implementing, seeding, and verifying the relational MySQL database (`BankSphereDB`) for the BankSphere Python console-based digital banking platform.

## 2. Sprint Scope

- **In Scope:** Repository scaffolding, ER diagram design, MySQL DDL (`sql/schema.sql`), realistic seed data (`sql/sample_data.sql`), rollback-safe schema verification (`sql/verify_schema.sql`), and validation documentation.
- **Out of Scope (Deferred to Sprint 2+):** Python entity classes, DAO layer, business services, console UI, automated `pytest` suites, and database connection utilities.

## 3. Task Completion Summary (`BS-1` – `BS-6`)

| Jira ID | Task | Primary Artifact(s) | Commit | Status |
| :---: | :--- | :--- | :--- | :---: |
| `BS-1` | Project structure initialization | Folder skeleton, `.gitignore`, `requirements.txt`, `README.md` | `64cbc71` | Done *(no `(BS-1)` tag in commit msg)* |
| `BS-2` | S1-T2 — Design ER Diagram | `docs/BankSphere_ER_Diagram.{drawio,svg,png}`, `docs/database_design.md` | `4633d52` | Done |
| `BS-3` | S1-T3 — Write DDL scripts | `sql/schema.sql` | `6e8a728` | Done |
| `BS-4` | S1-T4 — Insert sample data | `sql/sample_data.sql` | `04a5595` | Done |
| `BS-5` | S1-T5 — Verify the schema | `sql/verify_schema.sql`, `docs/sprint1_validation.md`, `docs/sprint1_test_output.txt` | `f87c525`, `ccdc68e` | Done (`45/45` PASS) |
| `BS-6` | S1-T6 — Sprint 1 Review | `docs/sprint1_review.md` | *Uncommitted* | **Pending Manual Approval** |

---

## 4. Database Design Summary

Cross-check of `docs/BankSphere_ER_Diagram.drawio`, `docs/database_design.md`, and `sql/schema.sql` confirms **exact 1-to-1 alignment**:

| Metric | ER Diagram | `sql/schema.sql` | Match |
| :--- | :---: | :---: | :---: |
| Entities / Tables | 6 | 6 (`Customer`, `Branch`, `Account`, `` `Transaction` ``, `Card`, `FraudFlag`) | ✅ |
| Total Attributes / Columns | 30 | 30 (5 + 3 + 6 + 6 + 5 + 5) | ✅ |
| Primary Keys (`INT`, `AUTO_INCREMENT`) | 6 | 6 | ✅ |
| Foreign Keys | 4 | 4 (`fk_account_customer`, `fk_transaction_account`, `fk_card_account`, `fk_fraudflag_transaction`) | ✅ |
| `UNIQUE` Constraints | 2 | 2 (`uq_customer_email`, `uq_customer_national_id`) | ✅ |
| `CHECK` Constraints | 2 | 2 (`chk_account_balance_non_negative`, `chk_transaction_amount_positive`) | ✅ |
| `DEFAULT` Clauses | 2 | 2 (`Account.Status = 'Active'`, `FraudFlag.Reviewed = FALSE`) | ✅ |
| Standalone / Optional Rules | `Branch` standalone; `RelatedAccountID` nullable (no FK) | Verified identically | ✅ |

- All tables use `InnoDB` and `utf8mb4` (`utf8mb4_0900_ai_ci`).
- Backticks enclose `` `Transaction` `` to avoid keyword conflicts.
- `sql/schema.sql` is non-destructive (`CREATE ... IF NOT EXISTS`), contains no `DROP`/`TRUNCATE`, no `ENUM` restrictions, and no `ON DELETE CASCADE`.

---

## 5. Sample Data Summary

`sql/sample_data.sql` seeds **90 fictional records** in foreign-key dependency order inside `START TRANSACTION; ... COMMIT;` with explicit column names and deterministic PKs:

| Table | Seed Count | Min Required | Coverage Highlights |
| :--- | :---: | :---: | :--- |
| `Customer` | 10 | 10 | Fictional Indian names, `@example.com` emails, unique synthetic IDs (`IND-BSP-10001`–`10010`) |
| `Branch` | 10 | 10 | Standalone; 10 Indian cities |
| `Account` | 15 | 10 | `Savings` & `Checking`; `Active`, `Inactive`, `Frozen`, `Closed`; `DEFAULT` exercised on rows `13`–`15` |
| `` `Transaction` `` | 30 | 10 | `15` Deposits, `8` Withdrawals, `7` Transfers (`RelatedAccountID` populated for transfers, `NULL` otherwise) |
| `Card` | 15 | 10 | Fictional masked numbers; `9` Active, `3` Blocked, `3` Expired |
| `FraudFlag` | 10 | 10 | `5` Reviewed, `5` Unreviewed (`DEFAULT` exercised on rows `2`–`4`); `1:N` demonstrated on Transaction `20` |

- **Referential integrity:** `0` orphan records across all 4 foreign-key relationships.
- **Balance reconciliation:** All **15 / 15** accounts reconcile to **`BalanceDiff = 0.00`** (including Account `12` `Closed` at `0.00`).

---

## 6. Schema Validation & Test Results

Evidence cross-verified against [sprint1_test_output.txt](sprint1_test_output.txt) and [sprint1_validation.md](sprint1_validation.md):

| Validation Metric | Verified Result |
| :--- | :--- |
| Total test cases (`TC-META-01` – `TC-POST-02`) | **45** |
| Passed | **45 / 45** |
| Preflight Gate (7 checks) | **All 7 PASS** |
| Expected constraint errors | **23** (`1048`: 8, `1062`: 8, `1452`: 4, `3819`: 3) |
| Unexpected SQL errors | **0** |
| Transaction rollback | **Successful** (negative test IDs `-9001`–`-9009` avoided advancing `AUTO_INCREMENT`) |
| Sample records preserved | **90 / 90** (`Unchanged = 1` for all 6 tables) |
| Temporary test rows remaining (`ID <= -9000`) | **0** across all 6 tables |
| Account balance reconciliation | **15 / 15** (`BalanceDiff = 0.00`) |

---

## 7. Repository & Security Review

- **Repository layout:** Clean separation (`docs/`, `sql/`, `entity/`, `dao/`, `exception/`, `main/`, `util/`, `tests/`).
- **Dependencies (`requirements.txt`):** Present with pinned versions including `mysql-connector-python==26.10.0` and `pytest==9.2.0`.
- **`.gitignore`:** Correctly excludes `__pycache__/`, `*.pyc`, `.env`, `.venv/`, `config.ini`, `db.properties`, `.pytest_cache/`, and `.DS_Store`.
- **Git history:** Clean, linear history on `main` synced with `origin/main` (`6` commits from `64cbc71` to `ccdc68e`).
- **Secret scan (18 tracked files):**
  - Private keys, AWS keys, GitHub tokens, password assignments: **0 findings**.
  - Non-`@example.com` emails: **0 findings**.
  - Local filesystem path: **Resolved** — replaced with portable repository-relative path `sql/verify_schema.sql` in `docs/sprint1_validation.md`.

---

## 8. Identified Issues & Limitations

| # | Severity | Issue / Limitation | Recommended Action |
| :-: | :---: | :--- | :--- |
| 1 | Low | `README.md` is empty (`0` bytes). | **Resolved** — comprehensive project README added with setup, ER diagram, verification guide, and Sprint 1 status. |
| 2 | Low | Initial commit `64cbc71` omits the `(BS-1)` Jira reference in its commit message. | Optional; retain linear history as-is (do not rewrite pushed history). |
| 3 | Low | `docs/sprint1_validation.md` contains one local `/Users/...` path in an example command. | **Resolved** — replaced with portable repo-relative path `sql/verify_schema.sql`. |
| 4 | Info | Original Hexaware case study document is not committed in the repository. | Alignment with Section 3.3 and Section 6.2 was verified against the task specifications; requirements outside those artifacts cannot be independently audited from repo files alone. |
| 5 | Info | Plain MySQL batch scripts lack top-level `IF`/`EXIT` outside stored procedures. | Documented in `sql/verify_schema.sql`; preflight gate printed `PASS` before Section 3 execution. |

**Blockers:** None identified.

---

## 9. Sprint Retrospective

- **What went well:** Clean dependency-ordered DDL, exact balance reconciliation across 90 seed rows, rollback-safe negative-ID verification suite, and 45/45 live MySQL 9.6 pass rate with zero unexpected errors.
- **What can improve:** Populate `README.md` early and avoid machine-specific paths in markdown CLI examples.

---

## 10. Definition of Done Checklist

- [x] ER diagram designed and exported (`drawio`, `svg`, `png`) with documentation
- [x] `sql/schema.sql` implements all 6 tables, 30 columns, 6 PKs, 4 FKs, 2 `UNIQUE`, 2 `CHECK`, 2 `DEFAULT`
- [x] `sql/sample_data.sql` seeds 90 valid, reconciled records (≥ 10 per table)
- [x] `sql/verify_schema.sql` executed cleanly against MySQL 9.6 (`45/45` PASS, `23` expected errors, `0` unexpected errors)
- [x] Execution evidence (`docs/sprint1_test_output.txt`) and validation matrix (`docs/sprint1_validation.md`) committed
- [x] No exposed credentials or secrets in tracked files
- [ ] **BS-6 Sprint 1 Review manually approved by reviewer** *(pending)*

---

## 11. Sprint 2 Readiness Assessment

**Ready for Sprint 2.** `BankSphereDB` is cleanly structured, seeded, reconciled, and verified with `InnoDB`, `utf8mb4`, `mysql-connector-python`, and `pytest` already listed in `requirements.txt`. Sprint 2 can safely proceed to implementing Python entity models, DB connection utilities, DAOs, exception handling, and unit tests.

---

## 12. Final Review Verdict

### **VERDICT: PASS** *(with minor non-blocking documentation recommendations)*

All core Sprint 1 database deliverables, integrity checks, and live MySQL 9.6 test evidence meet quality standards with **zero blockers** and **zero exposed secrets**. **BS-6 remains pending your final manual approval.**
