CREATE TRIGGER dbo.trg_ProductPrice_AuditUpdate
ON dbo.ProductPrice
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.PriceAudit (product_id, old_price, new_price, changed_by, changed_at)
    SELECT
        d.product_id,
        d.price,
        i.price,
        SYSTEM_USER,
        SYSUTCDATETIME()
    FROM deleted d
    JOIN inserted i ON d.product_id = i.product_id
    WHERE d.price <> i.price;
END;
GO

CREATE TRIGGER dbo.trg_ProductPrice_BlockBelowCost
ON dbo.ProductPrice
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Products p ON i.product_id = p.product_id
        WHERE i.price < p.cost_price
    )
    BEGIN
        INSERT INTO dbo.RejectedPriceAttempts (product_id, attempted_price, cost_price, attempted_by, attempted_at)
        SELECT
            i.product_id,
            i.price,
            p.cost_price,
            SYSTEM_USER,
            SYSUTCDATETIME()
        FROM inserted i
        JOIN dbo.Products p ON i.product_id = p.product_id
        WHERE i.price < p.cost_price;

        THROW 52001, 'Price cannot be below cost price.', 1;
    END;

    UPDATE p
    SET p.price = i.price
    FROM dbo.Products p
    JOIN inserted i ON p.product_id = i.product_id;
END;
GO

CREATE TRIGGER dbo.trg_AccountTransaction_Audit
ON dbo.AccountTransaction
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.TransactionAudit (txn_id, action_type, old_amount, new_amount, changed_by, changed_at)
    SELECT
        COALESCE(i.txn_id, d.txn_id),
        CASE
            WHEN i.txn_id IS NOT NULL AND d.txn_id IS NULL THEN 'INSERT'
            WHEN i.txn_id IS NOT NULL AND d.txn_id IS NOT NULL THEN 'UPDATE'
            ELSE 'DELETE'
        END,
        d.amount,
        i.amount,
        SYSTEM_USER,
        SYSUTCDATETIME()
    FROM inserted i
    FULL OUTER JOIN deleted d ON i.txn_id = d.txn_id;
END;
GO

CREATE VIEW dbo.vw_SavingsAccounts
AS
SELECT account_id, customer_id, account_type, balance
FROM dbo.Accounts
WHERE account_type = 'SAVINGS';
GO

CREATE TRIGGER dbo.trg_vw_SavingsAccounts_BlockNegative
ON dbo.vw_SavingsAccounts
INSTEAD OF UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted WHERE balance < 0)
        THROW 52002, 'Savings account balance cannot be negative.', 1;

    UPDATE a
    SET a.balance = i.balance
    FROM dbo.Accounts a
    JOIN inserted i ON a.account_id = i.account_id;
END;
GO

CREATE TRIGGER dbo.trg_Admissions_CheckCapacity
ON dbo.Admissions
INSTEAD OF INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Wards w ON i.ward_id = w.ward_id
        WHERE w.occupied_beds >= w.capacity
    )
        THROW 52003, 'Ward is at full capacity. Admission blocked.', 1;

    INSERT INTO dbo.Admissions (admission_id, patient_id, ward_id, admitted_at)
    SELECT admission_id, patient_id, ward_id, COALESCE(admitted_at, SYSUTCDATETIME())
    FROM inserted;

    UPDATE w
    SET w.occupied_beds = w.occupied_beds + c.cnt
    FROM dbo.Wards w
    JOIN (
        SELECT ward_id, COUNT(*) AS cnt
        FROM inserted
        GROUP BY ward_id
    ) c ON w.ward_id = c.ward_id;
END;
GO

CREATE TRIGGER dbo.trg_Admissions_Audit
ON dbo.Admissions
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.AdmissionAudit (admission_id, ward_id, action_type, changed_by, changed_at)
    SELECT
        COALESCE(i.admission_id, d.admission_id),
        COALESCE(i.ward_id, d.ward_id),
        CASE
            WHEN i.admission_id IS NOT NULL AND d.admission_id IS NULL THEN 'INSERT'
            WHEN i.admission_id IS NOT NULL AND d.admission_id IS NOT NULL THEN 'UPDATE'
            ELSE 'DELETE'
        END,
        SYSTEM_USER,
        SYSUTCDATETIME()
    FROM inserted i
    FULL OUTER JOIN deleted d ON i.admission_id = d.admission_id;
END;
GO