USE TelecomChurn;
GO

SELECT name
FROM sys.views
WHERE name IN (
    'vw_Customers_Clean',
    'vw_Payments_Clean',
    'vw_Churn_Clean'
);