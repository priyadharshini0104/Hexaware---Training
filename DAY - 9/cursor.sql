DECLARE @OrderId INT;
DECLARE order_cursor CURSOR FAST_FORWARD FOR
SELECT order_id
FROM dbo.orders
WHERE status = 'PENDING'
  AND DATEDIFF(DAY, order_date, GETDATE()) > 3;

OPEN order_cursor;
FETCH NEXT FROM order_cursor INTO @OrderId;

WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT INTO dbo.order_followups (order_id, created_at, note)
    VALUES (@OrderId, GETDATE(), 'Follow-up required');

    FETCH NEXT FROM order_cursor INTO @OrderId;
END;

CLOSE order_cursor;
DEALLOCATE order_cursor;

INSERT INTO dbo.order_followups (order_id, created_at, note)
SELECT order_id, GETDATE(), 'Follow-up required'
FROM dbo.orders
WHERE status = 'PENDING'
  AND DATEDIFF(DAY, order_date, GETDATE()) > 3;
GO

DECLARE @PolicyId INT;
DECLARE policy_cursor CURSOR FAST_FORWARD FOR
SELECT policy_id
FROM dbo.policies
WHERE status = 'ACTIVE'
  AND due_date < CAST(GETDATE() AS DATE);

OPEN policy_cursor;
FETCH NEXT FROM policy_cursor INTO @PolicyId;

WHILE @@FETCH_STATUS = 0
BEGIN
    UPDATE dbo.policies SET status = 'LAPSED' WHERE policy_id = @PolicyId;
    INSERT INTO dbo.policy_audit (policy_id, action_name, changed_at)
    VALUES (@PolicyId, 'MARKED_LAPSED', GETDATE());

    FETCH NEXT FROM policy_cursor INTO @PolicyId;
END;

CLOSE policy_cursor;
DEALLOCATE policy_cursor;

UPDATE dbo.policies
SET status = 'LAPSED'
WHERE status = 'ACTIVE'
  AND due_date < CAST(GETDATE() AS DATE);
GO

DECLARE @SubscriberId INT;
DECLARE sub_cursor CURSOR FAST_FORWARD FOR
SELECT subscriber_id
FROM dbo.subscribers
WHERE subscriber_type = 'PREPAID'
  AND balance_amount < 50;

OPEN sub_cursor;
FETCH NEXT FROM sub_cursor INTO @SubscriberId;

WHILE @@FETCH_STATUS = 0
BEGIN
    INSERT INTO dbo.notifications (subscriber_id, message, created_at)
    VALUES (@SubscriberId, 'Low balance alert', GETDATE());

    FETCH NEXT FROM sub_cursor INTO @SubscriberId;
END;

CLOSE sub_cursor;
DEALLOCATE sub_cursor;

INSERT INTO dbo.notifications (subscriber_id, message, created_at)
SELECT subscriber_id, 'Low balance alert', GETDATE()
FROM dbo.subscribers
WHERE subscriber_type = 'PREPAID'
  AND balance_amount < 50;
GO