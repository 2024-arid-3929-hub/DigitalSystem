/*
    ONLINEAPP DATABASE
    SQL Server / SQL Server Management Studio (SSMS)

    Run this script in a fresh SQL Server database context.
    It creates the database if it does not already exist.

    Contents:
      1. Database and tables
      2. Sample data
      3. Stored procedures (10 unique procedures)
      4. Functions (10 unique functions)
      5. Optional test queries (commented out)

    Notes:
      - Password and PIN values in the sample data are placeholders for learning.
        A production application must store securely salted password/PIN hashes.
      - The sample wallet balances and historical transactions are demonstration
        data and are not intended to represent a reconciled ledger.
*/

USE master;
GO

IF DB_ID(N'onlineapp') IS NULL
BEGIN
    CREATE DATABASE onlineapp;
END;
GO

USE onlineapp;
GO

/*==============================================================
  1. TABLES
==============================================================*/

IF OBJECT_ID(N'dbo.bill_payments', N'U') IS NOT NULL DROP TABLE dbo.bill_payments;
IF OBJECT_ID(N'dbo.audit_logs', N'U') IS NOT NULL DROP TABLE dbo.audit_logs;
IF OBJECT_ID(N'dbo.transactions', N'U') IS NOT NULL DROP TABLE dbo.transactions;
IF OBJECT_ID(N'dbo.wallets', N'U') IS NOT NULL DROP TABLE dbo.wallets;
IF OBJECT_ID(N'dbo.users', N'U') IS NOT NULL DROP TABLE dbo.users;
GO

CREATE TABLE dbo.users
(
    id INT IDENTITY(1,1) CONSTRAINT PK_users PRIMARY KEY,
    mobile_number VARCHAR(15) NOT NULL CONSTRAINT UQ_users_mobile UNIQUE,
    email VARCHAR(255) NULL CONSTRAINT UQ_users_email UNIQUE,
    password VARCHAR(255) NOT NULL,
    pin VARCHAR(10) NOT NULL,
    role VARCHAR(20) NOT NULL CONSTRAINT DF_users_role DEFAULT ('customer'),
    status VARCHAR(20) NOT NULL CONSTRAINT DF_users_status DEFAULT ('active'),
    kyc_level VARCHAR(20) NOT NULL CONSTRAINT DF_users_kyc DEFAULT ('pending'),
    created_at DATETIME2(0) NOT NULL CONSTRAINT DF_users_created DEFAULT (SYSDATETIME()),
    CONSTRAINT CK_users_role CHECK (role IN ('admin', 'merchant', 'customer')),
    CONSTRAINT CK_users_status CHECK (status IN ('active', 'suspended', 'locked')),
    CONSTRAINT CK_users_kyc CHECK (kyc_level IN ('pending', 'verified', 'rejected'))
);
GO

CREATE TABLE dbo.wallets
(
    id INT IDENTITY(1,1) CONSTRAINT PK_wallets PRIMARY KEY,
    user_id INT NOT NULL,
    currency VARCHAR(3) NOT NULL CONSTRAINT DF_wallets_currency DEFAULT ('PKR'),
    balance DECIMAL(12,2) NOT NULL CONSTRAINT DF_wallets_balance DEFAULT (0.00),
    is_locked BIT NOT NULL CONSTRAINT DF_wallets_locked DEFAULT (0),
    created_at DATETIME2(0) NOT NULL CONSTRAINT DF_wallets_created DEFAULT (SYSDATETIME()),
    CONSTRAINT FK_wallets_users FOREIGN KEY (user_id)
        REFERENCES dbo.users(id) ON DELETE CASCADE,
    CONSTRAINT UQ_wallets_user_currency UNIQUE (user_id, currency),
    CONSTRAINT CK_wallets_balance CHECK (balance >= 0)
);
GO

CREATE TABLE dbo.transactions
(
    id INT IDENTITY(1,1) CONSTRAINT PK_transactions PRIMARY KEY,
    reference_id VARCHAR(50) NOT NULL CONSTRAINT UQ_transactions_reference UNIQUE,
    sender_wallet_id INT NULL,
    receiver_wallet_id INT NULL,
    type VARCHAR(30) NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    fee DECIMAL(12,2) NOT NULL CONSTRAINT DF_transactions_fee DEFAULT (0.00),
    status VARCHAR(20) NOT NULL CONSTRAINT DF_transactions_status DEFAULT ('pending'),
    description VARCHAR(MAX) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT DF_transactions_created DEFAULT (SYSDATETIME()),
    CONSTRAINT FK_transactions_sender FOREIGN KEY (sender_wallet_id) REFERENCES dbo.wallets(id),
    CONSTRAINT FK_transactions_receiver FOREIGN KEY (receiver_wallet_id) REFERENCES dbo.wallets(id),
    CONSTRAINT CK_transactions_type CHECK (type IN ('deposit', 'withdrawal', 'p2p_transfer', 'bill_payment')),
    CONSTRAINT CK_transactions_amount CHECK (amount > 0),
    CONSTRAINT CK_transactions_fee CHECK (fee >= 0),
    CONSTRAINT CK_transactions_status CHECK (status IN ('pending', 'completed', 'failed'))
);
GO

CREATE TABLE dbo.bill_payments
(
    id INT IDENTITY(1,1) CONSTRAINT PK_bill_payments PRIMARY KEY,
    transaction_id INT NOT NULL,
    biller_category VARCHAR(50) NOT NULL,
    biller_name VARCHAR(100) NOT NULL,
    consumer_number VARCHAR(100) NOT NULL,
    amount_paid DECIMAL(12,2) NOT NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT DF_bill_payments_created DEFAULT (SYSDATETIME()),
    CONSTRAINT FK_bill_payments_transactions FOREIGN KEY (transaction_id)
        REFERENCES dbo.transactions(id) ON DELETE CASCADE,
    CONSTRAINT CK_bill_payments_amount CHECK (amount_paid > 0)
);
GO

CREATE TABLE dbo.audit_logs
(
    id INT IDENTITY(1,1) CONSTRAINT PK_audit_logs PRIMARY KEY,
    actor_id INT NULL,
    action VARCHAR(100) NOT NULL,
    target_entity VARCHAR(50) NULL,
    ip_address VARCHAR(45) NULL,
    created_at DATETIME2(0) NOT NULL CONSTRAINT DF_audit_logs_created DEFAULT (SYSDATETIME()),
    CONSTRAINT FK_audit_logs_users FOREIGN KEY (actor_id) REFERENCES dbo.users(id)
);
GO

/*==============================================================
  2. SAMPLE DATA
==============================================================*/

INSERT INTO dbo.users
    (mobile_number, email, password, pin, role, status, kyc_level)
VALUES
('03001111101','user1@email.com','$2y$10$hash01','1111','customer','active','verified'),
('03001111102','user2@email.com','$2y$10$hash02','2222','customer','active','verified'),
('03001111103','user3@email.com','$2y$10$hash03','3333','customer','active','pending'),
('03001111104','user4@email.com','$2y$10$hash04','4444','customer','active','verified'),
('03001111105','user5@email.com','$2y$10$hash05','5555','merchant','active','verified'),
('03001111106','user6@email.com','$2y$10$hash06','6666','customer','suspended','rejected'),
('03001111107','user7@email.com','$2y$10$hash07','7777','customer','active','verified'),
('03001111108','user8@email.com','$2y$10$hash08','8888','customer','active','verified'),
('03001111109','user9@email.com','$2y$10$hash09','9999','merchant','active','verified'),
('03001111110','user10@email.com','$2y$10$hash10','1234','customer','active','pending'),
('03001111111','user11@email.com','$2y$10$hash11','4321','customer','active','verified'),
('03001111112','user12@email.com','$2y$10$hash12','1122','customer','active','verified'),
('03001111113','user13@email.com','$2y$10$hash13','2233','merchant','active','verified'),
('03001111114','user14@email.com','$2y$10$hash14','3344','customer','locked','pending'),
('03001111115','user15@email.com','$2y$10$hash15','5566','customer','active','verified'),
('03001111116','user16@email.com','$2y$10$hash16','7890','customer','active','verified'),
('03001111117','user17@email.com','$2y$10$hash17','0987','merchant','active','verified'),
('03001111118','user18@email.com','$2y$10$hash18','1357','customer','active','pending'),
('03001111119','user19@email.com','$2y$10$hash19','2468','customer','active','verified'),
('03001111120','user20@email.com','$2y$10$hash20','3690','customer','active','verified'),
('03001111121','user21@email.com','$2y$10$hash21','1123','customer','active','verified'),
('03001111122','user22@email.com','$2y$10$hash22','2234','customer','active','verified'),
('03001111123','user23@email.com','$2y$10$hash23','3345','merchant','active','verified'),
('03001111124','user24@email.com','$2y$10$hash24','4456','customer','active','pending'),
('03001111125','user25@email.com','$2y$10$hash25','5567','customer','active','verified'),
('03001111126','user26@email.com','$2y$10$hash26','6678','customer','suspended','rejected'),
('03001111127','user27@email.com','$2y$10$hash27','7789','customer','active','verified'),
('03001111128','user28@email.com','$2y$10$hash28','8890','customer','active','verified'),
('03001111129','admin1@wallet.com','$2y$10$hash29','0000','admin','active','verified'),
('03001111130','admin2@wallet.com','$2y$10$hash30','9999','admin','active','verified');

INSERT INTO dbo.wallets (user_id, currency, balance, is_locked)
VALUES
(1,'PKR',12500.00,0),(2,'PKR',4500.50,0),(3,'PKR',1200.00,0),
(4,'PKR',32000.00,0),(5,'PKR',154000.00,0),(6,'PKR',0.00,1),
(7,'PKR',8900.25,0),(8,'PKR',6700.00,0),(9,'PKR',98000.00,0),
(10,'PKR',500.00,0),(11,'PKR',23000.00,0),(12,'PKR',1450.00,0),
(13,'PKR',78000.00,0),(14,'PKR',300.00,0),(15,'PKR',19000.00,0),
(16,'PKR',45000.00,0),(17,'PKR',210000.00,0),(18,'PKR',4300.00,0),
(19,'PKR',11200.00,0),(20,'PKR',5600.00,0),(21,'PKR',8800.00,0),
(22,'PKR',9900.00,0),(23,'PKR',65000.00,0),(24,'PKR',1200.00,0),
(25,'PKR',34000.00,0),(26,'PKR',0.00,1),(27,'PKR',15000.00,0),
(28,'PKR',7700.00,0),(29,'PKR',500000.00,0),(30,'PKR',500000.00,0);

INSERT INTO dbo.transactions
    (reference_id, sender_wallet_id, receiver_wallet_id, type, amount, fee, status, description)
VALUES
('TXN-2026-001',NULL,1,'deposit',10000.00,0.00,'completed','Bank Cash-In'),
('TXN-2026-002',NULL,2,'deposit',5000.00,0.00,'completed','Agent Cash-In'),
('TXN-2026-003',1,2,'p2p_transfer',1500.00,10.00,'completed','Friend Transfer'),
('TXN-2026-004',2,4,'p2p_transfer',500.00,5.00,'completed','Shared Meal'),
('TXN-2026-005',4,NULL,'bill_payment',2500.00,20.00,'completed','Electricity Bill'),
('TXN-2026-006',5,NULL,'bill_payment',1200.00,15.00,'completed','Internet Bill'),
('TXN-2026-007',NULL,7,'deposit',15000.00,0.00,'completed','ATM Deposit'),
('TXN-2026-008',7,8,'p2p_transfer',3000.00,10.00,'completed','Gift Payment'),
('TXN-2026-009',8,NULL,'withdrawal',2000.00,50.00,'completed','ATM Cash Withdrawal'),
('TXN-2026-010',NULL,10,'deposit',4000.00,0.00,'completed','Bank Cash-In'),
('TXN-2026-011',11,12,'p2p_transfer',1000.00,5.00,'completed','Pocket Money'),
('TXN-2026-012',12,NULL,'bill_payment',800.00,10.00,'completed','Mobile Topup'),
('TXN-2026-013',NULL,13,'deposit',50000.00,0.00,'completed','Business Capital'),
('TXN-2026-014',13,1,'p2p_transfer',5000.00,25.00,'completed','Invoice Settlement'),
('TXN-2026-015',15,16,'p2p_transfer',2500.00,10.00,'completed','Loan Repayment'),
('TXN-2026-016',16,NULL,'bill_payment',3400.00,20.00,'completed','Gas Bill'),
('TXN-2026-017',NULL,18,'deposit',6000.00,0.00,'completed','Cash-In'),
('TXN-2026-018',18,19,'p2p_transfer',1200.00,5.00,'completed','Transfer'),
('TXN-2026-019',19,NULL,'withdrawal',5000.00,50.00,'completed','Agent Cashout'),
('TXN-2026-020',NULL,20,'deposit',8000.00,0.00,'completed','Bank Cash-In'),
('TXN-2026-021',21,22,'p2p_transfer',400.00,2.00,'completed','Snacks'),
('TXN-2026-022',22,NULL,'bill_payment',1500.00,10.00,'completed','Water Bill'),
('TXN-2026-023',NULL,23,'deposit',30000.00,0.00,'completed','Merchant Deposit'),
('TXN-2026-024',23,24,'p2p_transfer',3000.00,15.00,'completed','Refund'),
('TXN-2026-025',25,NULL,'bill_payment',700.00,10.00,'completed','Mobile Load'),
('TXN-2026-026',NULL,27,'deposit',12000.00,0.00,'completed','Cash-In'),
('TXN-2026-027',27,28,'p2p_transfer',2200.00,10.00,'completed','Split Bill'),
('TXN-2026-028',28,NULL,'withdrawal',4000.00,40.00,'completed','ATM Withdrawal'),
('TXN-2026-029',1,3,'p2p_transfer',500.00,5.00,'failed','Failed Transaction Test'),
('TXN-2026-030',NULL,2,'deposit',1000.00,0.00,'completed','Quick Deposit'),
('TXN-2026-031',4,1,'p2p_transfer',1500.00,10.00,'completed','Transfer Back'),
('TXN-2026-032',7,NULL,'bill_payment',4500.00,25.00,'completed','Electricity Bill'),
('TXN-2026-033',8,10,'p2p_transfer',900.00,5.00,'completed','Payment'),
('TXN-2026-034',NULL,11,'deposit',7500.00,0.00,'completed','Salary Credit'),
('TXN-2026-035',11,NULL,'bill_payment',2200.00,15.00,'completed','Broadband Bill');

INSERT INTO dbo.bill_payments
    (transaction_id, biller_category, biller_name, consumer_number, amount_paid)
VALUES
(5,'electricity','IESCO','1012345678901',2500.00),
(6,'telecom','PTCL','0515551234',1200.00),
(12,'telecom','Zong','03121234567',800.00),
(16,'gas','SNGPL','9876543210',3400.00),
(22,'water','WASA','WASA-RAW-889',1500.00),
(25,'telecom','Telenor','03451234567',700.00),
(32,'electricity','LESCO','2098765432109',4500.00),
(35,'telecom','Nayatel','NYT-99882',2200.00),
(5,'electricity','IESCO','1012345678902',1500.00),
(16,'gas','SNGPL','9876543211',1100.00);

INSERT INTO dbo.audit_logs (actor_id, action, target_entity, ip_address)
VALUES
(29,'ADMIN_USER_LOGIN','auth','192.168.1.10'),
(30,'ADMIN_USER_LOGIN','auth','192.168.1.11'),
(1,'USER_LOGIN','auth','10.0.0.5'),
(2,'USER_LOGIN','auth','10.0.0.8'),
(29,'KYC_APPROVE','users','192.168.1.10'),
(30,'WALLET_LOCK','wallets','192.168.1.11'),
(5,'MERCHANT_LOGIN','auth','10.0.2.15'),
(3,'USER_LOGIN','auth','10.0.0.12'),
(4,'PIN_CHANGE','users','10.0.0.19'),
(29,'SYSTEM_REPORT_GENERATE','reports','192.168.1.10'),
(6,'USER_LOGIN_FAILED','auth','10.0.3.44'),
(7,'USER_LOGIN','auth','10.0.0.21'),
(8,'USER_LOGIN','auth','10.0.0.22'),
(30,'KYC_REJECT','users','192.168.1.11'),
(9,'MERCHANT_LOGIN','auth','10.0.2.20'),
(10,'USER_LOGIN','auth','10.0.0.25'),
(11,'USER_LOGIN','auth','10.0.0.26'),
(29,'USER_STATUS_UPDATE','users','192.168.1.10'),
(12,'USER_LOGIN','auth','10.0.0.29'),
(13,'MERCHANT_LOGIN','auth','10.0.2.30'),
(30,'TRANSACTION_REVERSE','transactions','192.168.1.11'),
(14,'USER_LOGIN_FAILED','auth','10.0.0.31'),
(15,'USER_LOGIN','auth','10.0.0.32'),
(16,'USER_LOGIN','auth','10.0.0.33'),
(29,'FEE_STRUCTURE_UPDATE','system','192.168.1.10'),
(17,'MERCHANT_LOGIN','auth','10.0.2.40'),
(18,'USER_LOGIN','auth','10.0.0.35'),
(19,'USER_LOGIN','auth','10.0.0.36'),
(20,'USER_LOGIN','auth','10.0.0.37'),
(30,'ADMIN_LOGOUT','auth','192.168.1.11');
GO

/*==============================================================
  3. STORED PROCEDURES (10 UNIQUE PROCEDURES)
==============================================================*/

CREATE OR ALTER PROCEDURE dbo.sp_RegisterUser
    @mobile_number VARCHAR(15),
    @email VARCHAR(255),
    @password VARCHAR(255),
    @pin VARCHAR(10),
    @role VARCHAR(20) = 'customer'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @mobile_number IS NULL OR LTRIM(RTRIM(@mobile_number)) = ''
        THROW 50001, 'Mobile number is required.', 1;
    IF @password IS NULL OR LTRIM(RTRIM(@password)) = ''
        THROW 50002, 'Password is required.', 1;
    IF @pin IS NULL OR LTRIM(RTRIM(@pin)) = ''
        THROW 50003, 'Transaction PIN is required.', 1;
    IF @role NOT IN ('admin', 'merchant', 'customer')
        THROW 50004, 'Invalid user role.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF EXISTS (SELECT 1 FROM dbo.users WHERE mobile_number = @mobile_number)
            THROW 50005, 'Mobile number is already registered.', 1;

        INSERT INTO dbo.users (mobile_number, email, password, pin, role, status, kyc_level)
        VALUES (@mobile_number, @email, @password, @pin, @role, 'active', 'pending');

        DECLARE @new_user_id INT = CONVERT(INT, SCOPE_IDENTITY());

        INSERT INTO dbo.wallets (user_id, currency, balance, is_locked)
        VALUES (@new_user_id, 'PKR', 0.00, 0);

        COMMIT TRANSACTION;

        SELECT @new_user_id AS new_user_id, 'User registered and wallet created.' AS result;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_TransferFunds
    @sender_wallet_id INT,
    @receiver_wallet_id INT,
    @amount DECIMAL(12,2),
    @fee DECIMAL(12,2) = 10.00,
    @pin VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @amount <= 0 THROW 50010, 'Transfer amount must be greater than zero.', 1;
    IF @fee < 0 THROW 50011, 'Fee cannot be negative.', 1;
    IF @sender_wallet_id = @receiver_wallet_id THROW 50012, 'Sender and receiver wallets must be different.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @sender_balance DECIMAL(12,2),
                @sender_locked BIT,
                @sender_pin VARCHAR(10),
                @sender_status VARCHAR(20),
                @receiver_locked BIT,
                @receiver_status VARCHAR(20);

        SELECT @sender_balance = w.balance,
               @sender_locked = w.is_locked,
               @sender_pin = u.pin,
               @sender_status = u.status
        FROM dbo.wallets AS w WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.users AS u ON u.id = w.user_id
        WHERE w.id = @sender_wallet_id;

        IF @sender_balance IS NULL THROW 50013, 'Sender wallet does not exist.', 1;
        IF @sender_locked = 1 OR @sender_status <> 'active'
            THROW 50014, 'Sender wallet or user account is not active.', 1;
        IF @sender_pin <> @pin THROW 50015, 'Invalid transaction PIN.', 1;

        SELECT @receiver_locked = w.is_locked,
               @receiver_status = u.status
        FROM dbo.wallets AS w WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.users AS u ON u.id = w.user_id
        WHERE w.id = @receiver_wallet_id;

        IF @receiver_locked IS NULL THROW 50016, 'Receiver wallet does not exist.', 1;
        IF @receiver_locked = 1 OR @receiver_status <> 'active'
            THROW 50017, 'Receiver wallet or user account is not active.', 1;
        IF @sender_balance < (@amount + @fee)
            THROW 50018, 'Insufficient balance including fee.', 1;

        UPDATE dbo.wallets
        SET balance = balance - (@amount + @fee)
        WHERE id = @sender_wallet_id;

        UPDATE dbo.wallets
        SET balance = balance + @amount
        WHERE id = @receiver_wallet_id;

        INSERT INTO dbo.transactions
            (reference_id, sender_wallet_id, receiver_wallet_id, type, amount, fee, status, description)
        VALUES
            ('TXN-' + CONVERT(VARCHAR(36), NEWID()), @sender_wallet_id, @receiver_wallet_id,
             'p2p_transfer', @amount, @fee, 'completed', 'P2P transfer');

        COMMIT TRANSACTION;
        SELECT 'Transfer completed successfully.' AS result;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DepositFunds
    @wallet_id INT,
    @amount DECIMAL(12,2),
    @description VARCHAR(MAX) = 'Cash Deposit'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @amount <= 0 THROW 50020, 'Deposit amount must be greater than zero.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.wallets WITH (UPDLOCK)
        SET balance = balance + @amount
        WHERE id = @wallet_id AND is_locked = 0;

        IF @@ROWCOUNT = 0 THROW 50021, 'Wallet does not exist or is locked.', 1;

        INSERT INTO dbo.transactions
            (reference_id, sender_wallet_id, receiver_wallet_id, type, amount, fee, status, description)
        VALUES
            ('DEP-' + CONVERT(VARCHAR(36), NEWID()), NULL, @wallet_id,
             'deposit', @amount, 0.00, 'completed', @description);

        COMMIT TRANSACTION;
        SELECT 'Deposit completed successfully.' AS result;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_WithdrawFunds
    @wallet_id INT,
    @amount DECIMAL(12,2),
    @fee DECIMAL(12,2) = 50.00,
    @pin VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @amount <= 0 THROW 50030, 'Withdrawal amount must be greater than zero.', 1;
    IF @fee < 0 THROW 50031, 'Fee cannot be negative.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @balance DECIMAL(12,2), @user_pin VARCHAR(10), @locked BIT, @user_status VARCHAR(20);

        SELECT @balance = w.balance, @user_pin = u.pin,
               @locked = w.is_locked, @user_status = u.status
        FROM dbo.wallets AS w WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.users AS u ON u.id = w.user_id
        WHERE w.id = @wallet_id;

        IF @balance IS NULL THROW 50032, 'Wallet does not exist.', 1;
        IF @locked = 1 OR @user_status <> 'active'
            THROW 50033, 'Wallet or user account is not active.', 1;
        IF @user_pin <> @pin THROW 50034, 'Incorrect transaction PIN.', 1;
        IF @balance < (@amount + @fee)
            THROW 50035, 'Insufficient funds for withdrawal and fee.', 1;

        UPDATE dbo.wallets
        SET balance = balance - (@amount + @fee)
        WHERE id = @wallet_id;

        INSERT INTO dbo.transactions
            (reference_id, sender_wallet_id, receiver_wallet_id, type, amount, fee, status, description)
        VALUES
            ('WDR-' + CONVERT(VARCHAR(36), NEWID()), @wallet_id, NULL,
             'withdrawal', @amount, @fee, 'completed', 'Cash withdrawal');

        COMMIT TRANSACTION;
        SELECT 'Withdrawal completed successfully.' AS result;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_PayBill
    @wallet_id INT,
    @biller_category VARCHAR(50),
    @biller_name VARCHAR(100),
    @consumer_number VARCHAR(100),
    @amount DECIMAL(12,2),
    @fee DECIMAL(12,2) = 20.00,
    @pin VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @amount <= 0 THROW 50040, 'Bill amount must be greater than zero.', 1;
    IF @fee < 0 THROW 50041, 'Fee cannot be negative.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @balance DECIMAL(12,2), @user_pin VARCHAR(10), @locked BIT, @user_status VARCHAR(20);

        SELECT @balance = w.balance, @user_pin = u.pin,
               @locked = w.is_locked, @user_status = u.status
        FROM dbo.wallets AS w WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.users AS u ON u.id = w.user_id
        WHERE w.id = @wallet_id;

        IF @balance IS NULL THROW 50042, 'Wallet does not exist.', 1;
        IF @locked = 1 OR @user_status <> 'active'
            THROW 50043, 'Wallet or user account is not active.', 1;
        IF @user_pin <> @pin THROW 50044, 'Invalid transaction PIN.', 1;
        IF @balance < (@amount + @fee)
            THROW 50045, 'Insufficient balance for bill payment.', 1;

        UPDATE dbo.wallets
        SET balance = balance - (@amount + @fee)
        WHERE id = @wallet_id;

        DECLARE @transaction_id INT;

        INSERT INTO dbo.transactions
            (reference_id, sender_wallet_id, receiver_wallet_id, type, amount, fee, status, description)
        VALUES
            ('BILL-' + CONVERT(VARCHAR(36), NEWID()), @wallet_id, NULL,
             'bill_payment', @amount, @fee, 'completed', 'Bill payment: ' + @biller_name);

        SET @transaction_id = CONVERT(INT, SCOPE_IDENTITY());

        INSERT INTO dbo.bill_payments
            (transaction_id, biller_category, biller_name, consumer_number, amount_paid)
        VALUES
            (@transaction_id, @biller_category, @biller_name, @consumer_number, @amount);

        COMMIT TRANSACTION;
        SELECT @transaction_id AS transaction_id, 'Bill paid successfully.' AS result;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_UpdateUserStatus
    @user_id INT,
    @new_status VARCHAR(20),
    @actor_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @new_status NOT IN ('active', 'suspended', 'locked')
        THROW 50050, 'Invalid user status.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.users
        SET status = @new_status
        WHERE id = @user_id;

        IF @@ROWCOUNT = 0 THROW 50051, 'User does not exist.', 1;

        INSERT INTO dbo.audit_logs (actor_id, action, target_entity, ip_address)
        VALUES (@actor_id, 'USER_STATUS_UPDATE_' + UPPER(@new_status), 'users', NULL);

        COMMIT TRANSACTION;
        SELECT 'User status updated successfully.' AS result;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_UpdateKycStatus
    @user_id INT,
    @kyc_level VARCHAR(20),
    @actor_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @kyc_level NOT IN ('pending', 'verified', 'rejected')
        THROW 50060, 'Invalid KYC level.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.users
        SET kyc_level = @kyc_level
        WHERE id = @user_id;

        IF @@ROWCOUNT = 0 THROW 50061, 'User does not exist.', 1;

        INSERT INTO dbo.audit_logs (actor_id, action, target_entity, ip_address)
        VALUES (@actor_id, 'KYC_' + UPPER(@kyc_level), 'users', NULL);

        COMMIT TRANSACTION;
        SELECT 'KYC status updated successfully.' AS result;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_LockWallet
    @wallet_id INT,
    @is_locked BIT,
    @actor_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @is_locked IS NULL THROW 50070, 'Lock status must be 0 or 1.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.wallets
        SET is_locked = @is_locked
        WHERE id = @wallet_id;

        IF @@ROWCOUNT = 0 THROW 50071, 'Wallet does not exist.', 1;

        INSERT INTO dbo.audit_logs (actor_id, action, target_entity, ip_address)
        VALUES
            (@actor_id, CASE WHEN @is_locked = 1 THEN 'WALLET_LOCK' ELSE 'WALLET_UNLOCK' END,
             'wallets', NULL);

        COMMIT TRANSACTION;
        SELECT 'Wallet lock status updated successfully.' AS result;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ChangeUserPin
    @user_id INT,
    @old_pin VARCHAR(10),
    @new_pin VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    IF @new_pin IS NULL OR LTRIM(RTRIM(@new_pin)) = ''
        THROW 50080, 'New PIN is required.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        UPDATE dbo.users
        SET pin = @new_pin
        WHERE id = @user_id AND pin = @old_pin;

        IF @@ROWCOUNT = 0
            THROW 50081, 'User does not exist or old PIN is incorrect.', 1;

        INSERT INTO dbo.audit_logs (actor_id, action, target_entity, ip_address)
        VALUES (@user_id, 'PIN_CHANGE', 'users', NULL);

        COMMIT TRANSACTION;
        SELECT 'PIN changed successfully.' AS result;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_LogAuditAction
    @actor_id INT,
    @action VARCHAR(100),
    @target_entity VARCHAR(50),
    @ip_address VARCHAR(45)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.audit_logs (actor_id, action, target_entity, ip_address)
    VALUES (@actor_id, @action, @target_entity, @ip_address);

    SELECT 'Audit log recorded successfully.' AS result;
END;
GO

/*==============================================================
  4. FUNCTIONS (10 UNIQUE FUNCTIONS)
==============================================================*/

-- 4.1 Scalar-valued functions

CREATE OR ALTER FUNCTION dbo.fn_GetUserBalance (@user_id INT)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @balance DECIMAL(12,2);

    SELECT @balance = balance
    FROM dbo.wallets
    WHERE user_id = @user_id AND currency = 'PKR';

    RETURN ISNULL(@balance, 0.00);
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_GetTotalTransactionFees (@wallet_id INT)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @total_fee DECIMAL(12,2);

    SELECT @total_fee = SUM(fee)
    FROM dbo.transactions
    WHERE sender_wallet_id = @wallet_id
      AND status = 'completed';

    RETURN ISNULL(@total_fee, 0.00);
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_CountUserTransactions (@wallet_id INT)
RETURNS INT
AS
BEGIN
    DECLARE @total INT;

    SELECT @total = COUNT(*)
    FROM dbo.transactions
    WHERE sender_wallet_id = @wallet_id
       OR receiver_wallet_id = @wallet_id;

    RETURN ISNULL(@total, 0);
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_IsWalletLocked (@wallet_id INT)
RETURNS BIT
AS
BEGIN
    DECLARE @locked BIT;

    SELECT @locked = is_locked
    FROM dbo.wallets
    WHERE id = @wallet_id;

    RETURN ISNULL(@locked, 1);
END;
GO

-- 4.2 Inline table-valued functions

CREATE OR ALTER FUNCTION dbo.fn_GetTransactionsByWallet (@wallet_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT id, reference_id, sender_wallet_id, receiver_wallet_id,
           type, amount, fee, status, description, created_at
    FROM dbo.transactions
    WHERE sender_wallet_id = @wallet_id
       OR receiver_wallet_id = @wallet_id
);
GO

CREATE OR ALTER FUNCTION dbo.fn_GetBillPaymentsByCategory (@category VARCHAR(50))
RETURNS TABLE
AS
RETURN
(
    SELECT bp.id, bp.transaction_id, bp.biller_category, bp.biller_name,
           bp.consumer_number, bp.amount_paid, bp.created_at,
           t.reference_id, t.status
    FROM dbo.bill_payments AS bp
    INNER JOIN dbo.transactions AS t ON t.id = bp.transaction_id
    WHERE LOWER(bp.biller_category) = LOWER(@category)
);
GO

CREATE OR ALTER FUNCTION dbo.fn_GetAuditLogsByActor (@actor_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT id, actor_id, action, target_entity, ip_address, created_at
    FROM dbo.audit_logs
    WHERE actor_id = @actor_id
);
GO

-- 4.3 Multi-statement table-valued functions

CREATE OR ALTER FUNCTION dbo.fn_GetUserSummaryReport()
RETURNS @SummaryTable TABLE
(
    user_id INT,
    mobile_number VARCHAR(15),
    email VARCHAR(255),
    role VARCHAR(20),
    kyc_level VARCHAR(20),
    wallet_id INT,
    balance DECIMAL(12,2),
    is_locked BIT
)
AS
BEGIN
    INSERT INTO @SummaryTable
        (user_id, mobile_number, email, role, kyc_level, wallet_id, balance, is_locked)
    SELECT u.id, u.mobile_number, u.email, u.role, u.kyc_level,
           w.id, w.balance, w.is_locked
    FROM dbo.users AS u
    LEFT JOIN dbo.wallets AS w ON w.user_id = u.id;

    RETURN;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_GetMerchantTransactionSummary()
RETURNS @MerchantSummary TABLE
(
    merchant_user_id INT,
    wallet_id INT,
    total_received_amount DECIMAL(12,2),
    total_transactions INT
)
AS
BEGIN
    INSERT INTO @MerchantSummary
        (merchant_user_id, wallet_id, total_received_amount, total_transactions)
    SELECT u.id, w.id,
           ISNULL(SUM(CASE WHEN t.status = 'completed' THEN t.amount ELSE 0 END), 0.00),
           COUNT(CASE WHEN t.status = 'completed' THEN t.id END)
    FROM dbo.users AS u
    INNER JOIN dbo.wallets AS w ON w.user_id = u.id
    LEFT JOIN dbo.transactions AS t ON t.receiver_wallet_id = w.id
    WHERE u.role = 'merchant'
    GROUP BY u.id, w.id;

    RETURN;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_GetFailedTransactionsReport()
RETURNS @FailedTxns TABLE
(
    transaction_id INT,
    reference_id VARCHAR(50),
    type VARCHAR(30),
    amount DECIMAL(12,2),
    description VARCHAR(MAX),
    created_at DATETIME2(0)
)
AS
BEGIN
    INSERT INTO @FailedTxns
        (transaction_id, reference_id, type, amount, description, created_at)
    SELECT id, reference_id, type, amount, description, created_at
    FROM dbo.transactions
    WHERE status = 'failed';

    RETURN;
END;
GO

/*==============================================================
  5. OPTIONAL TEST QUERIES
  Uncomment and run individually when you want to test.
  These statements change data (wallet balances, PINs, statuses).
==============================================================*/

-- EXEC dbo.sp_RegisterUser
--     @mobile_number = '03009999999',
--     @email = 'testuser@email.com',
--     @password = 'replace-with-a-secure-password-hash',
--     @pin = '1234',
--     @role = 'customer';

-- EXEC dbo.sp_DepositFunds @wallet_id = 1, @amount = 5000.00, @description = 'Test Deposit';
-- EXEC dbo.sp_TransferFunds @sender_wallet_id = 1, @receiver_wallet_id = 2,
--     @amount = 1000.00, @fee = 10.00, @pin = '1111';
-- EXEC dbo.sp_WithdrawFunds @wallet_id = 2, @amount = 500.00, @fee = 50.00, @pin = '2222';
-- EXEC dbo.sp_PayBill @wallet_id = 1, @biller_category = 'electricity',
--     @biller_name = 'IESCO', @consumer_number = '1012345678999',
--     @amount = 1200.00, @fee = 20.00, @pin = '1111';
-- EXEC dbo.sp_UpdateUserStatus @user_id = 3, @new_status = 'suspended', @actor_id = 29;
-- EXEC dbo.sp_UpdateKycStatus @user_id = 3, @kyc_level = 'verified', @actor_id = 29;
-- EXEC dbo.sp_LockWallet @wallet_id = 6, @is_locked = 0, @actor_id = 29;
-- EXEC dbo.sp_ChangeUserPin @user_id = 1, @old_pin = '1111', @new_pin = '4321';
-- EXEC dbo.sp_LogAuditAction @actor_id = 1, @action = 'CUSTOM_TEST_ACTION',
--     @target_entity = 'system', @ip_address = '127.0.0.1';

-- Function tests (read-only):
-- SELECT dbo.fn_GetUserBalance(1) AS User1_Balance;
-- SELECT dbo.fn_GetTotalTransactionFees(1) AS User1_FeesPaid;
-- SELECT dbo.fn_CountUserTransactions(1) AS User1_TxnCount;
-- SELECT dbo.fn_IsWalletLocked(6) AS IsWallet6_Locked;
-- SELECT * FROM dbo.fn_GetTransactionsByWallet(1);
-- SELECT * FROM dbo.fn_GetBillPaymentsByCategory('electricity');
-- SELECT * FROM dbo.fn_GetAuditLogsByActor(29);
-- SELECT * FROM dbo.fn_GetUserSummaryReport();
-- SELECT * FROM dbo.fn_GetMerchantTransactionSummary();
-- SELECT * FROM dbo.fn_GetFailedTransactionsReport();

-- View sample tables:
-- SELECT * FROM dbo.users;
-- SELECT * FROM dbo.wallets;
-- SELECT * FROM dbo.transactions;
-- SELECT * FROM dbo.bill_payments;
-- SELECT * FROM dbo.audit_logs;
GO

PRINT 'onlineapp database script completed successfully.';
GO
