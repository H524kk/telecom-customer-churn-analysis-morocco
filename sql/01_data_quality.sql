
-- Each result should have zero rows.
SELECT s.*
FROM dbo.Subscriptions AS s
LEFT JOIN dbo.Customers AS c ON s.customer_id = c.customer_id
WHERE c.customer_id IS NULL;

SELECT p.*
FROM dbo.Payments AS p
LEFT JOIN dbo.Subscriptions AS s ON p.subscription_id = s.subscription_id
WHERE s.subscription_id IS NULL;

SELECT ch.*
FROM dbo.Churn AS ch
LEFT JOIN dbo.Subscriptions AS s ON ch.subscription_id = s.subscription_id
WHERE s.subscription_id IS NULL;

-- Summary: orphan rows by relationship.
SELECT 'Subscriptions -> Customers' AS relationship, COUNT(*) AS orphan_rows
FROM dbo.Subscriptions AS s
LEFT JOIN dbo.Customers AS c ON s.customer_id = c.customer_id
WHERE c.customer_id IS NULL
UNION ALL
SELECT 'Payments -> Subscriptions', COUNT(*)
FROM dbo.Payments AS p
LEFT JOIN dbo.Subscriptions AS s ON p.subscription_id = s.subscription_id
WHERE s.subscription_id IS NULL
UNION ALL
SELECT 'Churn -> Subscriptions', COUNT(*)
FROM dbo.Churn AS ch
LEFT JOIN dbo.Subscriptions AS s ON ch.subscription_id = s.subscription_id
WHERE s.subscription_id IS NULL;

-- End of read-only data quality assessment.
