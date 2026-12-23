-- ============================================================================
-- BankSphere — Digital Banking Platform
-- Hexaware Mavericks Python Foundation Training (Incremental Capstone)
-- ============================================================================
-- Task     : S1-T3 — Write the DDL Scripts (Jira: BS-3)
-- Sprint   : Sprint 1 — Database Development
-- Database : BankSphereDB
-- RDBMS    : MySQL 8.0+ / MySQL 9.6 (macOS ARM64)
-- Engine   : InnoDB | Charset: utf8mb4 | Collation: utf8mb4_0900_ai_ci
-- Schema   : Exact Section 3.3 specification & approved docs/ ER Diagram
-- ============================================================================
-- Safety & Design Notes:
--   1. Non-destructive script: uses CREATE DATABASE/TABLE IF NOT EXISTS.
--      Contains NO DROP DATABASE or DROP TABLE statements.
--   2. No credentials are hardcoded in this script.
--   3. Tables are ordered by foreign-key dependencies (roots first):
--        Level 0 (independent): Customer, Branch (standalone)
--        Level 1 (depends on Customer): Account
--        Level 2 (depends on Account) : `Transaction`, Card
--        Level 3 (depends on `Transaction`): FraudFlag
--   4. Nullability assumption: The case study explicitly specifies NULL only
--      for Transaction.RelatedAccountID. Mandatory columns (names, types,
--      dates, amounts, statuses, reasons, flags, and all 4 foreign-key
--      columns) are declared NOT NULL to preserve data and referential
--      integrity. Transaction.RelatedAccountID remains INT NULL with no FK.
--   5. `Transaction` is enclosed in backticks to avoid reserved/keyword
--      conflicts in SQL tooling and queries.
--   6. No ON DELETE CASCADE clauses, ENUM restrictions, triggers, stored
--      procedures, or extra entities/columns are introduced.
-- ============================================================================

CREATE DATABASE IF NOT EXISTS BankSphereDB
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

USE BankSphereDB;

-- ----------------------------------------------------------------------------
-- Table 1: Customer (5 columns)
-- Stores registered customer profile and unique identity details.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS Customer (
    CustomerID  INT          NOT NULL AUTO_INCREMENT,
    FirstName   VARCHAR(50)  NOT NULL,
    LastName    VARCHAR(50)  NOT NULL,
    Email       VARCHAR(100) NOT NULL,
    NationalID  VARCHAR(30)  NOT NULL,

    PRIMARY KEY (CustomerID),
    CONSTRAINT uq_customer_email       UNIQUE (Email),
    CONSTRAINT uq_customer_national_id UNIQUE (NationalID)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- Table 2: Branch (3 columns — Standalone)
-- Maintains bank branch directory records. No foreign-key relationships.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS Branch (
    BranchID    INT          NOT NULL AUTO_INCREMENT,
    BranchName  VARCHAR(100) NOT NULL,
    City        VARCHAR(50)  NOT NULL,

    PRIMARY KEY (BranchID)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- Table 3: Account (6 columns)
-- Represents bank accounts owned by customers.
-- Dependency: Customer (CustomerID)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS Account (
    AccountID    INT           NOT NULL AUTO_INCREMENT,
    CustomerID   INT           NOT NULL,
    AccountType  VARCHAR(20)   NOT NULL,
    Balance      DECIMAL(15,2) NOT NULL,
    OpenedDate   DATE          NOT NULL,
    Status       VARCHAR(20)   NOT NULL DEFAULT 'Active',

    PRIMARY KEY (AccountID),
    CONSTRAINT fk_account_customer
        FOREIGN KEY (CustomerID) REFERENCES Customer (CustomerID),
    CONSTRAINT chk_account_balance_non_negative
        CHECK (Balance >= 0)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- Table 4: Transaction (6 columns)
-- Records financial transactions executed against accounts.
-- Dependency: Account (AccountID)
-- Note: RelatedAccountID is optional (NULL) and intentionally has NO FK.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `Transaction` (
    TransactionID     INT           NOT NULL AUTO_INCREMENT,
    AccountID         INT           NOT NULL,
    TransactionType   VARCHAR(20)   NOT NULL,
    Amount            DECIMAL(15,2) NOT NULL,
    TransactionDate   DATETIME      NOT NULL,
    RelatedAccountID  INT           NULL,

    PRIMARY KEY (TransactionID),
    CONSTRAINT fk_transaction_account
        FOREIGN KEY (AccountID) REFERENCES Account (AccountID),
    CONSTRAINT chk_transaction_amount_positive
        CHECK (Amount > 0)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- Table 5: Card (5 columns)
-- Stores masked card details issued against customer bank accounts.
-- Dependency: Account (AccountID)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS Card (
    CardID            INT         NOT NULL AUTO_INCREMENT,
    AccountID         INT         NOT NULL,
    CardNumberMasked  VARCHAR(20) NOT NULL,
    ExpiryDate        DATE        NOT NULL,
    Status            VARCHAR(20) NOT NULL,

    PRIMARY KEY (CardID),
    CONSTRAINT fk_card_account
        FOREIGN KEY (AccountID) REFERENCES Account (AccountID)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;

-- ----------------------------------------------------------------------------
-- Table 6: FraudFlag (5 columns)
-- Tracks fraud alerts linked to suspicious transactions.
-- Dependency: `Transaction` (TransactionID)
-- Note: BOOLEAN is stored as TINYINT(1) in MySQL; FALSE maps to 0.
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS FraudFlag (
    FlagID         INT          NOT NULL AUTO_INCREMENT,
    TransactionID  INT          NOT NULL,
    Reason         VARCHAR(200) NOT NULL,
    FlaggedOn      DATETIME     NOT NULL,
    Reviewed       BOOLEAN      NOT NULL DEFAULT FALSE,

    PRIMARY KEY (FlagID),
    CONSTRAINT fk_fraudflag_transaction
        FOREIGN KEY (TransactionID) REFERENCES `Transaction` (TransactionID)
) ENGINE = InnoDB
  DEFAULT CHARSET = utf8mb4
  COLLATE = utf8mb4_0900_ai_ci;
