SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @FromAccountId INT = 101;
DECLARE @ToAccountId INT = 102;
DECLARE @Amount DECIMAL(18,2) = 500.00;
DECLARE @Fee DECIMAL(18,2) = 15.00;
DECLARE @ForceFailure BIT = 1;

BEGIN TRY
    BEGIN TRAN;

    DECLARE @FromStatus VARCHAR(20);
    DECLARE @FromBalance DECIMAL(18,2);
    DECLARE @ToStatus VARCHAR(20);

    SELECT @FromStatus = status, @FromBalance = balance
    FROM accounts WITH (UPDLOCK, ROWLOCK)
    WHERE account_id = @FromAccountId;

    SELECT @ToStatus = status
    FROM accounts WITH (UPDLOCK, ROWLOCK)
    WHERE account_id = @ToAccountId;

    IF @FromStatus <> 'ACTIVE' OR @ToStatus <> 'ACTIVE'
        THROW 50001, 'One or both accounts are not active.', 1;

    IF @FromBalance < @Amount
        THROW 50002, 'Insufficient balance for transfer.', 1;

    UPDATE accounts
    SET balance = balance - @Amount
    WHERE account_id = @FromAccountId;

    IF @ForceFailure = 1
        THROW 50003, 'Simulated failure after debit.', 1;

    UPDATE accounts
    SET balance = balance + @Amount
    WHERE account_id = @ToAccountId;

    SAVE TRANSACTION FeeSavepoint;

    BEGIN TRY
        INSERT INTO fee_ledger (account_id, fee_amount, created_at)
        VALUES (@FromAccountId, @Fee, GETDATE());
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION FeeSavepoint;
    END CATCH;

    COMMIT TRAN;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRAN;
    THROW;
END CATCH;