-- Session A
BEGIN TRAN;
UPDATE accounts SET balance = balance - 100 WHERE account_id = 1;
WAITFOR DELAY '00:00:05';
UPDATE accounts SET balance = balance + 100 WHERE account_id = 2;
COMMIT TRAN;

-- Session B
BEGIN TRAN;
UPDATE accounts SET balance = balance - 50 WHERE account_id = 2;
WAITFOR DELAY '00:00:05';
UPDATE accounts SET balance = balance + 50 WHERE account_id = 1;
COMMIT TRAN;

-- Consistent lock order fix (both sessions lock smaller account_id first)
BEGIN TRAN;
UPDATE accounts SET balance = balance - 100 WHERE account_id = 1;
UPDATE accounts SET balance = balance + 100 WHERE account_id = 2;
COMMIT TRAN;