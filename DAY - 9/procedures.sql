CREATE FUNCTION dbo.fn_OrderTotalWithTax
(
    @OrderId INT,
    @TaxRate DECIMAL(5,4)
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @Subtotal DECIMAL(18,2);
    SELECT @Subtotal = SUM(quantity * unit_price)
    FROM dbo.order_items
    WHERE order_id = @OrderId;
    RETURN ROUND(COALESCE(@Subtotal, 0) * (1 + @TaxRate), 2);
END;
GO

CREATE FUNCTION dbo.fn_CustomerOrders
(
    @CustomerId INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT order_id, order_date, status
    FROM dbo.orders
    WHERE customer_id = @CustomerId
);
GO

CREATE PROCEDURE dbo.usp_PlaceOrder
    @CustomerId INT,
    @ProductId INT,
    @Qty INT,
    @UnitPrice DECIMAL(18,2),
    @NewOrderId INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        DECLARE @CurrentStock INT;
        SELECT @CurrentStock = stock_qty
        FROM dbo.products WITH (UPDLOCK, ROWLOCK)
        WHERE product_id = @ProductId;

        IF @CurrentStock IS NULL OR @CurrentStock < @Qty
            THROW 51001, 'Insufficient stock for order.', 1;

        INSERT INTO dbo.orders (customer_id, order_date, status)
        VALUES (@CustomerId, GETDATE(), 'PENDING');

        SET @NewOrderId = SCOPE_IDENTITY();

        INSERT INTO dbo.order_items (order_id, product_id, quantity, unit_price)
        VALUES (@NewOrderId, @ProductId, @Qty, @UnitPrice);

        UPDATE dbo.products
        SET stock_qty = stock_qty - @Qty
        WHERE product_id = @ProductId;

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE FUNCTION dbo.fn_PremiumWithNoClaimDiscount
(
    @BasePremium DECIMAL(18,2),
    @ClaimFreeYears INT
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @DiscountRate DECIMAL(5,4) = CASE
        WHEN @ClaimFreeYears >= 5 THEN 0.25
        WHEN @ClaimFreeYears >= 3 THEN 0.15
        WHEN @ClaimFreeYears >= 1 THEN 0.05
        ELSE 0.00
    END;
    RETURN ROUND(@BasePremium * (1 - @DiscountRate), 2);
END;
GO

CREATE FUNCTION dbo.fn_AgentRenewalQuotes
(
    @AgentId INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT policy_id, policy_number, due_date, premium_amount
    FROM dbo.policies
    WHERE agent_id = @AgentId
      AND status = 'ACTIVE'
);
GO

CREATE PROCEDURE dbo.usp_RenewPolicy
    @PolicyId INT,
    @NewPremium DECIMAL(18,2)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        IF NOT EXISTS (SELECT 1 FROM dbo.policies WHERE policy_id = @PolicyId AND status = 'ACTIVE')
            THROW 51002, 'Policy is not active.', 1;

        IF EXISTS (SELECT 1 FROM dbo.claims WHERE policy_id = @PolicyId AND status = 'PENDING')
            THROW 51003, 'Pending claim exists.', 1;

        UPDATE dbo.policies
        SET premium_amount = @NewPremium,
            due_date = DATEADD(YEAR, 1, due_date)
        WHERE policy_id = @PolicyId;

        INSERT INTO dbo.policy_audit (policy_id, action_name, new_premium, changed_at)
        VALUES (@PolicyId, 'RENEWED', @NewPremium, GETDATE());

        COMMIT TRAN;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE PROCEDURE dbo.usp_SearchPolicies
    @PolicyNumber NVARCHAR(50) = NULL,
    @Status NVARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Sql NVARCHAR(MAX) = N'SELECT policy_id, policy_number, status, due_date FROM dbo.policies WHERE 1 = 1';

    IF @PolicyNumber IS NOT NULL
        SET @Sql += N' AND policy_number LIKE @PolicyNumber';

    IF @Status IS NOT NULL
        SET @Sql += N' AND status = @Status';

    EXEC sp_executesql
        @Sql,
        N'@PolicyNumber NVARCHAR(50), @Status NVARCHAR(20)',
        @PolicyNumber = @PolicyNumber,
        @Status = @Status;
END;
GO

CREATE FUNCTION dbo.fn_ValidityDaysLeft
(
    @ValidityEndDate DATE
)
RETURNS INT
AS
BEGIN
    RETURN DATEDIFF(DAY, CAST(GETDATE() AS DATE), @ValidityEndDate);
END;
GO

CREATE FUNCTION dbo.fn_LastFiveRecharges
(
    @SubscriberId INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP 5 recharge_id, amount, recharge_date
    FROM dbo.recharge_history
    WHERE subscriber_id = @SubscriberId
    ORDER BY recharge_date DESC
);
GO

CREATE PROCEDURE dbo.usp_Recharge
    @SubscriberId INT,
    @PlanId INT,
    @Amount DECIMAL(18,2),
    @NewBalance DECIMAL(18,2) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        IF @Amount <= 0
            THROW 51004, 'Recharge amount must be positive.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.plans WHERE plan_id = @PlanId AND is_active = 1)
            THROW 51005, 'Invalid or inactive plan.', 1;

        UPDATE dbo.subscribers
        SET balance_amount = balance_amount + @Amount,
            plan_id = @PlanId
        WHERE subscriber_id = @SubscriberId;

        IF @@ROWCOUNT = 0
            THROW 51006, 'Subscriber not found.', 1;

        SELECT @NewBalance = balance_amount
        FROM dbo.subscribers
        WHERE subscriber_id = @SubscriberId;

        INSERT INTO dbo.recharge_history (subscriber_id, plan_id, amount, recharge_date)
        VALUES (@SubscriberId, @PlanId, @Amount, GETDATE());

        COMMIT TRAN;
        RETURN 1;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO