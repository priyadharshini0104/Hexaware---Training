UPDATE dbo.ProductPrice SET price = 150.00 WHERE product_id = 1;

UPDATE dbo.ProductPrice
SET price = CASE product_id WHEN 1 THEN 160.00 WHEN 2 THEN 220.00 ELSE price END
WHERE product_id IN (1, 2);

UPDATE dbo.Accounts
SET balance = balance - 200.00
WHERE account_id IN (10, 11, 12, 13, 14);

INSERT INTO dbo.Admissions (admission_id, patient_id, ward_id)
VALUES (1001, 501, 1), (1002, 502, 1);

EXEC sp_configure 'nested triggers', 1;
RECONFIGURE;
ALTER DATABASE CURRENT SET RECURSIVE_TRIGGERS OFF;