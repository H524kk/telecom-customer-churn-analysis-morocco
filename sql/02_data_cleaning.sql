USE TelecomChurn;
GO

CREATE OR ALTER VIEW dbo.vw_Customers_Clean AS
SELECT
    customer_id,
    CASE
        WHEN NULLIF(TRIM(city), '') IS NULL
            THEN 'Unknown'
        ELSE UPPER(LEFT(TRIM(city), 1))
            + LOWER(SUBSTRING(TRIM(city), 2, 50))
    END AS city,
    customer_segment,
    acquisition_channel,
    signup_date
FROM dbo.Customers;
GO

CREATE OR ALTER VIEW dbo.vw_Payments_Clean AS
WITH RankedPayments AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY invoice_number
            ORDER BY payment_id
        ) AS rn
    FROM dbo.Payments
)
SELECT
    payment_id,
    invoice_number,
    subscription_id,
    invoice_date,
    invoice_amount_mad,
    amount_paid_mad,
    payment_date,
    CASE
        WHEN payment_method IS NULL
            AND payment_status = 'Unpaid'
            THEN 'Not Applicable'
        WHEN NULLIF(TRIM(payment_method), '') IS NULL
            THEN 'Unknown'
        ELSE UPPER(TRIM(payment_method))
    END AS payment_method,
    payment_status
FROM RankedPayments
WHERE rn = 1;
GO

CREATE OR ALTER VIEW dbo.vw_Churn_Clean AS
SELECT
    churn_id,
    subscription_id,
    churn_date,
    COALESCE(NULLIF(TRIM(churn_reason), ''),
             'Unknown') AS churn_reason
FROM dbo.Churn;
GO

SELECT 'Customers' AS table_name, COUNT(*) AS Total
FROM dbo.vw_Customers_Clean

UNION ALL

SELECT 'Payments', COUNT(*)
FROM dbo.vw_Payments_Clean

UNION ALL

SELECT 'Churn', COUNT(*)
FROM dbo.vw_Churn_Clean;