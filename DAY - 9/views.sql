CREATE VIEW dbo.vw_OrderSummary
AS
SELECT
    o.order_id,
    o.customer_id,
    o.order_date,
    o.status,
    SUM(oi.quantity * oi.unit_price) AS order_total
FROM dbo.orders o
JOIN dbo.order_items oi ON o.order_id = oi.order_id
GROUP BY o.order_id, o.customer_id, o.order_date, o.status;
GO

CREATE VIEW dbo.vw_LowStock
AS
SELECT
    product_id,
    product_name,
    stock_qty
FROM dbo.products
WHERE stock_qty < 10
WITH CHECK OPTION;
GO

CREATE VIEW dbo.vw_DailySalesTotals
WITH SCHEMABINDING
AS
SELECT
    CAST(o.order_date AS DATE) AS sales_day,
    SUM(oi.quantity * oi.unit_price) AS total_sales,
    COUNT_BIG(*) AS line_count
FROM dbo.orders o
JOIN dbo.order_items oi ON o.order_id = oi.order_id
GROUP BY CAST(o.order_date AS DATE);
GO

CREATE UNIQUE CLUSTERED INDEX IX_vw_DailySalesTotals_Day
ON dbo.vw_DailySalesTotals (sales_day);
GO

CREATE VIEW dbo.vw_PolicyDue
AS
SELECT
    policy_id,
    policy_number,
    customer_id,
    due_date,
    premium_amount,
    status
FROM dbo.policies
WHERE status = 'ACTIVE'
  AND due_date >= CAST(GETDATE() AS DATE)
  AND due_date <= DATEADD(DAY, 30, CAST(GETDATE() AS DATE));
GO

CREATE VIEW dbo.vw_PrepaidSubscribers
AS
SELECT
    subscriber_id,
    plan_id,
    balance_amount,
    validity_end_date
FROM dbo.subscribers
WHERE subscriber_type = 'PREPAID'
WITH CHECK OPTION;
GO

CREATE VIEW dbo.vw_RechargeSummary
AS
SELECT
    subscriber_id,
    COUNT(*) AS total_recharges,
    SUM(amount) AS total_recharged,
    MAX(recharge_date) AS last_recharge_date
FROM dbo.recharge_history
GROUP BY subscriber_id;
GO