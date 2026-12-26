SET NOCOUNT ON;

DECLARE @CustomerId INT = 201;
DECLARE @ProductId INT = 901;
DECLARE @Qty INT = 2;

BEGIN TRY
    BEGIN TRAN;

    DECLARE @CurrentStock INT;

    SELECT @CurrentStock = stock_qty
    FROM inventory WITH (UPDLOCK, ROWLOCK)
    WHERE product_id = @ProductId;

    IF @CurrentStock IS NULL OR @CurrentStock < @Qty
        THROW 50020, 'Insufficient stock to reserve order.', 1;

    UPDATE inventory
    SET stock_qty = stock_qty - @Qty
    WHERE product_id = @ProductId;

    INSERT INTO orders (customer_id, order_date, status)
    VALUES (@CustomerId, GETDATE(), 'RESERVED');

    DECLARE @OrderId INT = SCOPE_IDENTITY();

    INSERT INTO order_items (order_id, product_id, quantity)
    VALUES (@OrderId, @ProductId, @Qty);

    COMMIT TRAN;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRAN;
    THROW;
END CATCH;

SET TRANSACTION ISOLATION LEVEL SNAPSHOT;
SELECT product_id, stock_qty FROM inventory WHERE product_id = 901;

SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT product_id, stock_qty FROM inventory WHERE product_id = 901;