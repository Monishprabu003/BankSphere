# BankSphere — Database Design Documentation

**Project:** BankSphere — Digital Banking Platform  
**Training Program:** Hexaware Mavericks Python Foundation Training (Incremental Capstone)  
**Sprint:** Sprint 1 — Database Development  
**Task:** S1-T2 — Design the ER Diagram (`BS-2`)  
**Target RDBMS:** MySQL  

---

## 1. Visual Diagrams

- **Editable Draw.io Source:** [BankSphere_ER_Diagram.drawio](BankSphere_ER_Diagram.drawio)
- **Vector Export (SVG):** [BankSphere_ER_Diagram.svg](BankSphere_ER_Diagram.svg)
- **High-Resolution Preview (PNG):** [BankSphere_ER_Diagram.png](BankSphere_ER_Diagram.png)

![BankSphere Entity Relationship Diagram](BankSphere_ER_Diagram.png)

---

## 2. Schema Summary

| Metric | Count |
| :--- | :---: |
| Entities (Tables) | **6** |
| Total Attributes (Columns) | **30** |
| Primary Keys (`PK`) | **6** |
| Foreign Keys (`FK`) | **4** |
| Unique Constraints (`UQ`) | **2** |
| Relationships (1:N, Crow's Foot) | **4** |

---

## 3. Entities & Attributes

### 3.1 `Customer` (5 attributes)
Stores registered bank customer profile and unique identity details.

| Attribute | Data Type | Key / Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `CustomerID` | `INT` | `PRIMARY KEY`, `AUTO_INCREMENT` | Unique customer identifier |
| `FirstName` | `VARCHAR(50)` | — | Customer's first name |
| `LastName` | `VARCHAR(50)` | — | Customer's last name |
| `Email` | `VARCHAR(100)` | `UNIQUE` | Unique contact email address |
| `NationalID` | `VARCHAR(30)` | `UNIQUE` | Unique government-issued national ID |

### 3.2 `Account` (6 attributes)
Represents bank accounts owned by customers, tracking type, balance, opening date, and lifecycle status.

| Attribute | Data Type | Key / Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `AccountID` | `INT` | `PRIMARY KEY`, `AUTO_INCREMENT` | Unique account identifier |
| `CustomerID` | `INT` | `FOREIGN KEY` → `Customer.CustomerID` | Owner of the account |
| `AccountType` | `VARCHAR(20)` | — | Account classification (e.g., Savings, Checking) |
| `Balance` | `DECIMAL(15,2)` | `CHECK (Balance >= 0)` | Prevents negative account balances |
| `OpenedDate` | `DATE` | — | Date the account was opened |
| `Status` | `VARCHAR(20)` | `DEFAULT 'Active'` | Account status; defaults to `'Active'` |

### 3.3 `Transaction` (6 attributes)
Records financial transactions executed against accounts.

| Attribute | Data Type | Key / Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `TransactionID` | `INT` | `PRIMARY KEY`, `AUTO_INCREMENT` | Unique transaction identifier |
| `AccountID` | `INT` | `FOREIGN KEY` → `Account.AccountID` | Account on which the transaction occurred |
| `TransactionType` | `VARCHAR(20)` | — | Transaction category (e.g., Deposit, Withdrawal, Transfer) |
| `Amount` | `DECIMAL(15,2)` | `CHECK (Amount > 0)` | Ensures strictly positive transaction amounts |
| `TransactionDate` | `DATETIME` | — | Timestamp of the transaction |
| `RelatedAccountID` | `INT` | `NULLABLE` *(No FK)* | Optional counterparty account reference; intentionally not declared as a foreign key |

### 3.4 `Branch` (3 attributes — Standalone)
Maintains bank branch directory records. **Standalone entity with no foreign key relationships** to other tables in this schema.

| Attribute | Data Type | Key / Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `BranchID` | `INT` | `PRIMARY KEY`, `AUTO_INCREMENT` | Unique branch identifier |
| `BranchName` | `VARCHAR(100)` | — | Name of the bank branch |
| `City` | `VARCHAR(50)` | — | City where the branch operates |

### 3.5 `Card` (5 attributes)
Stores masked card details issued against customer bank accounts.

| Attribute | Data Type | Key / Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `CardID` | `INT` | `PRIMARY KEY`, `AUTO_INCREMENT` | Unique card identifier |
| `AccountID` | `INT` | `FOREIGN KEY` → `Account.AccountID` | Linked bank account |
| `CardNumberMasked` | `VARCHAR(20)` | — | Masked card number for display/security |
| `ExpiryDate` | `DATE` | — | Card expiration date |
| `Status` | `VARCHAR(20)` | — | Card lifecycle status |

### 3.6 `FraudFlag` (5 attributes)
Tracks automated or manual fraud alerts linked to suspicious transactions.

| Attribute | Data Type | Key / Constraints | Notes |
| :--- | :--- | :--- | :--- |
| `FlagID` | `INT` | `PRIMARY KEY`, `AUTO_INCREMENT` | Unique fraud flag identifier |
| `TransactionID` | `INT` | `FOREIGN KEY` → `Transaction.TransactionID` | Flagged transaction |
| `Reason` | `VARCHAR(200)` | — | Description of why the transaction was flagged |
| `FlaggedOn` | `DATETIME` | — | Timestamp when the flag was raised |
| `Reviewed` | `BOOLEAN` | `DEFAULT FALSE` | Review status; defaults to `FALSE` |

---

## 4. Relationships (Crow's Foot Notation)

All four relationships are **One-to-Many (`1:N`)**, depicted with mandatory one (`||`) on the parent side and zero-or-many (`0<`) on the child side:

| # | Parent (1 Side) | Child (N Side) | Foreign Key Column | Cardinality | Description |
| :-: | :--- | :--- | :--- | :---: | :--- |
| 1 | `Customer.CustomerID` | `Account.CustomerID` | `Account.CustomerID` | `1:N` | A customer can own zero, one, or many accounts; each account belongs to exactly one customer. |
| 2 | `Account.AccountID` | `Transaction.AccountID` | `Transaction.AccountID` | `1:N` | An account can have zero, one, or many transactions; each transaction references one primary account. |
| 3 | `Account.AccountID` | `Card.AccountID` | `Card.AccountID` | `1:N` | An account can have zero, one, or many cards issued against it; each card is linked to one account. |
| 4 | `Transaction.TransactionID` | `FraudFlag.TransactionID` | `FraudFlag.TransactionID` | `1:N` | A transaction can trigger zero, one, or many fraud flags; each fraud flag references one transaction. |

### Explicitly Excluded Relationships
- **`Branch`** remains standalone as specified by the Hexaware case study schema.
- **`Transaction.RelatedAccountID`** is nullable/optional and is **not** declared as a foreign key constraint.

---

## 5. Key Integrity & Constraint Design Notes

- **Entity Integrity:** Every entity uses an `INT PRIMARY KEY AUTO_INCREMENT` surrogate key (`CustomerID`, `AccountID`, `TransactionID`, `BranchID`, `CardID`, `FlagID`).
- **Referential Integrity:** Exactly 4 foreign keys enforce valid parent-child associations (`Account.CustomerID`, `Transaction.AccountID`, `Card.AccountID`, `FraudFlag.TransactionID`).
- **Uniqueness:** `Customer.Email` and `Customer.NationalID` enforce `UNIQUE` constraints to prevent duplicate customer registrations.
- **Domain Integrity:**
  - `Account.Balance` uses `DECIMAL(15,2)` for exact monetary precision with `CHECK (Balance >= 0)`.
  - `Transaction.Amount` uses `DECIMAL(15,2)` with `CHECK (Amount > 0)`.
- **Default Values:**
  - `Account.Status` defaults to `'Active'`.
  - `FraudFlag.Reviewed` defaults to `FALSE`.
- **Sensitive Data Hygiene:** `Card.CardNumberMasked` stores only masked card numbers (`VARCHAR(20)`), never raw PAN data.

---

## 6. Notation Legend

| Badge | Meaning |
| :---: | :--- |
| `PK` | Primary Key — unique identifier for each row |
| `FK` | Foreign Key — references a parent table's primary key |
| `UQ` | Unique — disallows duplicate values in the column |
| `AI` | Auto Increment — MySQL automatically assigns sequential IDs |
| `NULL` | Nullable / optional attribute (no foreign key constraint) |
