CREATE PROCEDURE dbo.usp_PriceReport_Sorted
    @SortColumn SYSNAME = 'price',
    @SortDirection VARCHAR(4) = 'ASC'
AS
BEGIN
    SET NOCOUNT ON;

    IF @SortColumn NOT IN ('product_id', 'price', 'updated_at')
        THROW 52010, 'Invalid sort column.', 1;

    IF UPPER(@SortDirection) NOT IN ('ASC', 'DESC')
        THROW 52011, 'Invalid sort direction.', 1;

    DECLARE @Sql NVARCHAR(MAX) =
        N'SELECT product_id, price, updated_at FROM dbo.ProductPrice ORDER BY ' +
        QUOTENAME(@SortColumn) + N' ' + UPPER(@SortDirection) + N';';

    EXEC sp_executesql @Sql;
END;
GO

CREATE PROCEDURE dbo.usp_SearchAccounts
    @CustomerId INT = NULL,
    @AccountType VARCHAR(20) = NULL,
    @MinBalance DECIMAL(18,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Sql NVARCHAR(MAX) =
        N'SELECT account_id, customer_id, account_type, balance FROM dbo.Accounts WHERE 1 = 1';

    IF @CustomerId IS NOT NULL
        SET @Sql += N' AND customer_id = @CustomerId';

    IF @AccountType IS NOT NULL
        SET @Sql += N' AND account_type = @AccountType';

    IF @MinBalance IS NOT NULL
        SET @Sql += N' AND balance >= @MinBalance';

    EXEC sp_executesql
        @Sql,
        N'@CustomerId INT, @AccountType VARCHAR(20), @MinBalance DECIMAL(18,2)',
        @CustomerId = @CustomerId,
        @AccountType = @AccountType,
        @MinBalance = @MinBalance;
END;
GO

CREATE PROCEDURE dbo.usp_WardAdmissionCount
    @WardTable SYSNAME,
    @TotalAdmissions INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    IF @WardTable NOT IN ('Admissions_ICU', 'Admissions_General', 'Admissions_Pediatrics')
        THROW 52012, 'Invalid ward table.', 1;

    DECLARE @Sql NVARCHAR(MAX) =
        N'SELECT @CountOut = COUNT(*) FROM dbo.' + QUOTENAME(@WardTable) + N';';

    EXEC sp_executesql
        @Sql,
        N'@CountOut INT OUTPUT',
        @CountOut = @TotalAdmissions OUTPUT;
END;
GO