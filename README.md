# BankSphere — Digital Banking Platform

> **Hexaware Mavericks Python Foundation Training — Incremental Capstone Project**  
> **Current Status:** Sprint 1 (Database Development) complete & verified (`45/45` PASS); **BS-6 Sprint 1 Review pending final manual approval**.  
> **Note:** Sprint 1 focuses exclusively on database development. Python console application functionality (`entity/`, `dao/`, `exception/`, `main/`, `util/`, `tests/`) is **not yet implemented** and is planned for Sprint 2+.

---

## 1. Project Overview & Objectives

**BankSphere** is a console-based digital banking platform designed to model core retail banking workflows including customer registration, account management, deposits/withdrawals/transfers, card issuance, branch directories, and fraud-flag tracking.

### Core Objectives
- Design a normalized, constraint-enforced MySQL relational schema (`BankSphereDB`).
- Seed realistic, mathematically reconciled fictional banking data for development and QA.
- Verify entity, referential, domain, uniqueness, and default-value integrity via rollback-safe SQL tests.
- Build a layered Python console application on top of this database in subsequent sprints.

---

## 2. Technology Stack

| Layer | Technology | Status |
| :--- | :--- | :---: |
| Database | MySQL 8.0+ / MySQL 9.6 (`InnoDB`, `utf8mb4`) | Implemented (Sprint 1) |
| Schema & QA | SQL DDL, DML Seed, Transactional Verification Suite | Implemented (Sprint 1) |
| Diagramming | Draw.io (`.drawio`, `.svg`, `.png`) | Implemented (Sprint 1) |
| Application | Python 3.x (Console-based OOP / DAO Architecture) | Planned (Sprint 2+) |
| DB Driver | `mysql-connector-python==26.10.0` (`requirements.txt`) | Installed / Planned |
| Testing | `pytest==9.2.0` (`requirements.txt`) | Installed / Planned |

---

## 3. Repository Structure

```text
BankSphere/
├── docs/
│   ├── BankSphere_ER_Diagram.drawio   # Editable Draw.io ER diagram
│   ├── BankSphere_ER_Diagram.svg      # Vector export
│   ├── BankSphere_ER_Diagram.png      # High-resolution PNG preview
│   ├── database_design.md             # Entities, relationships & constraints doc
│   ├── sprint1_validation.md          # 45-case validation matrix (45/45 PASS)
│   ├── sprint1_test_output.txt        # Live MySQL 9.6 verification output
│   └── sprint1_review.md              # Sprint 1 audit & review report (BS-6)
├── sql/
│   ├── schema.sql                     # Non-destructive DDL (6 tables, 30 columns)
│   ├── sample_data.sql                # 90 reconciled fictional seed records
│   └── verify_schema.sql              # Rollback-safe 45-case constraint test suite
├── entity/                            # Planned (Sprint 2+)
├── dao/                               # Planned (Sprint 2+)
├── exception/                         # Planned (Sprint 2+)
├── main/                              # Planned (Sprint 2+)
├── util/                              # Planned (Sprint 2+)
├── tests/                             # Planned (Sprint 2+)
├── requirements.txt
├── .gitignore
└── README.md
```

---

## 4. Database Architecture (`BankSphereDB`)

BankSphere uses **6 entities**, **30 attributes**, **6 `AUTO_INCREMENT` primary keys**, **4 foreign keys**, **2 `UNIQUE` constraints**, **2 `CHECK` constraints**, and **2 `DEFAULT` clauses**:

| Entity | Columns | Key / Constraint Highlights |
| :--- | :---: | :--- |
| `Customer` | 5 | PK `CustomerID`; `UNIQUE` on `Email` and `NationalID` |
| `Branch` | 3 | PK `BranchID`; **standalone** entity (no FK relationships) |
| `Account` | 6 | PK `AccountID`; FK `CustomerID`; `CHECK (Balance >= 0)`; `Status DEFAULT 'Active'` |
| `` `Transaction` `` | 6 | PK `TransactionID`; FK `AccountID`; `CHECK (Amount > 0)`; `RelatedAccountID INT NULL` (no FK) |
| `Card` | 5 | PK `CardID`; FK `AccountID`; stores masked card numbers only |
| `FraudFlag` | 5 | PK `FlagID`; FK `TransactionID`; `Reviewed DEFAULT FALSE` |

![BankSphere Entity Relationship Diagram](docs/BankSphere_ER_Diagram.png)

For full attribute and relationship documentation, see [docs/database_design.md](docs/database_design.md).

---

## 5. Prerequisites & Database Setup

### Prerequisites
- MySQL Server **8.0+** or **9.6** installed and running locally
- `mysql` CLI client available on your `PATH`
- Run all commands from the **repository root** (`BankSphere/`)

### 1. Create the Schema
```bash
mysql -u root -p < sql/schema.sql
```
*(Prompts for your MySQL password; creates `BankSphereDB` and all 6 tables non-destructively using `CREATE ... IF NOT EXISTS`.)*

### 2. Insert Sample Data (Empty Tables Only)
```bash
mysql -u root -p < sql/sample_data.sql
```
*(Seeds 90 fictional, reconciled records inside `START TRANSACTION; ... COMMIT;`. Intended for empty tables only—re-running fails fast with Error `1062` instead of inserting duplicates.)*

### 3. Run Safe Schema Verification
```bash
mysql --force --table -u root -p < sql/verify_schema.sql
```
- **Why `--force`?** The suite intentionally tests invalid inserts to verify constraints. `--force` lets the `mysql` client continue after expected errors (`1048`, `1062`, `1452`, `3819`).
- **Preflight Gate (Section 2B):** Confirms `@@SESSION.foreign_key_checks = 1`, `InnoDB` on all 6 tables, required parent IDs, no duplicate `Email`/`NationalID`, no self-transfers, and no collisions in the negative test ID range (`<= -9000` / `-99999`). Check that `OVERALL PREFLIGHT GATE` shows `PASS`.
- **Expected Constraint Errors:** `23` total (`1048`: 8 `NOT NULL`, `1062`: 8 `PK`/`UNIQUE`, `1452`: 4 `FK`, `3819`: 3 `CHECK`). Any other error code is an unexpected failure.
- **Zero Side Effects:** Mutating tests use negative IDs (`-9001`–`-9009`) inside `START TRANSACTION; ... ROLLBACK;`, preserving all 90 sample records and avoiding unnecessary `AUTO_INCREMENT` advancement.

---

## 6. Sprint 1 Achievements & Validation Results

- **ER Diagram (`BS-2`):** Editable Draw.io, SVG, PNG, and [database_design.md](docs/database_design.md)
- **DDL Schema (`BS-3`):** [sql/schema.sql](sql/schema.sql) (6 tables, 30 columns, `InnoDB`, `utf8mb4`)
- **Sample Data (`BS-4`):** [sql/sample_data.sql](sql/sample_data.sql) (90 rows; `15/15` balances reconciled to `0.00`)
- **Verification (`BS-5`):** **45 / 45 PASS** on MySQL 9.6 — `23` expected errors, `0` unexpected errors, `90/90` sample rows preserved, `0` temporary rows remaining (`docs/sprint1_validation.md`, `docs/sprint1_test_output.txt`)
- **Sprint 1 Review (`BS-6`):** [docs/sprint1_review.md](docs/sprint1_review.md) — Verdict: **PASS** *(pending final manual approval)*
