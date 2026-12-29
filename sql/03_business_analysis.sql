/*
    Telecom Customer Churn Analysis
    Phase 03 - Advanced SQL Business Analysis
    SQL Server / SSMS

    Prerequisite: run 02_data_cleaning.sql to create the clean views.
    Reporting period: 2024-01-01 through 2025-12-31.
    Currency: Moroccan dirham (MAD).
    All queries are read-only. Synthetic data only.

    Metric definitions:
    - Overall observed churn share: period churned subscriptions divided by
      unique subscriptions exposed at any point in the reporting period.
      It is not the sum or average of the monthly churn rates.
    - Monthly churn rate: churn among opening active subscriptions divided
      by the same opening active population; same-month new starts
      are excluded from both numerator and denominator.
    - MRR lost: recurring monthly fee at cancellation, not a cumulative
      or forecast revenue loss.
    - Billed amount and cash collected are different measures.
    - All segment comparisons are descriptive, not causal.
*/

USE TelecomChurn;
GO

IF OBJECT_ID(N'dbo.vw_Customers_Clean', N'V') IS NULL
OR OBJECT_ID(N'dbo.vw_Payments_Clean', N'V') IS NULL
OR OBJECT_ID(N'dbo.vw_Churn_Clean', N'V') IS NULL
    THROW 50003, 'Run 02_data_cleaning.sql first to create the clean views.', 1;

DECLARE @StartDate DATE = '20240101';
DECLARE @EndDate   DATE = '20251231';
DECLARE @BaselineDate DATE = '20240401';

-- ============================================================
-- 1. CUSTOMER AND SUBSCRIPTION KPIs
-- ============================================================

;WITH Population AS (
    SELECT s.subscription_id, s.customer_id, s.monthly_fee_mad,
           ch.churn_date,
           CASE WHEN ch.churn_date BETWEEN @StartDate AND @EndDate
                THEN 1 ELSE 0 END AS is_churned
    FROM dbo.Subscriptions AS s
    LEFT JOIN dbo.vw_Churn_Clean AS ch
        ON s.subscription_id = ch.subscription_id
    WHERE s.start_date <= @EndDate
      AND (ch.churn_date IS NULL OR ch.churn_date >= @StartDate)
)
SELECT COUNT(*) AS total_exposed_customers,
       SUM(is_churned) AS churned_customers,
       SUM(CASE WHEN churn_date IS NULL OR churn_date > @EndDate
                THEN 1 ELSE 0 END) AS active_customers_at_end,
       CAST(100.0 * SUM(is_churned) / NULLIF(COUNT(*), 0)
            AS DECIMAL(8,2)) AS observed_churn_share_pct,
       SUM(CASE WHEN churn_date IS NULL OR churn_date > @EndDate
                THEN monthly_fee_mad ELSE 0 END) AS active_mrr_at_end_mad,
       SUM(CASE WHEN is_churned = 1 THEN monthly_fee_mad ELSE 0 END)
           AS churned_mrr_mad
FROM Population;

-- ============================================================
-- 2. FINANCIAL KPIs: CLEAN INVOICE-LEVEL DATA
-- ============================================================

SELECT COUNT(*) AS unique_invoices,
       SUM(invoice_amount_mad) AS total_billed_mad,
       SUM(amount_paid_mad) AS collected_on_period_invoices_mad,
       SUM(invoice_amount_mad - amount_paid_mad) AS outstanding_amount_mad,
       CAST(100.0 * SUM(amount_paid_mad)
            / NULLIF(SUM(invoice_amount_mad), 0) AS DECIMAL(8,2))
           AS collection_rate_pct,
       SUM(CASE WHEN payment_status = 'Late' THEN 1 ELSE 0 END)
           AS late_invoices,
       SUM(CASE WHEN payment_status = 'Unpaid' THEN 1 ELSE 0 END)
           AS unpaid_invoices
FROM dbo.vw_Payments_Clean
WHERE invoice_date BETWEEN @StartDate AND @EndDate;

-- ============================================================
-- 3. CHURN BY CONTRACT, INTERNET PLAN, CITY, AUTOPAY, SEGMENT
-- ============================================================

;WITH CustomerBase AS (
    SELECT s.subscription_id, s.contract_type, s.internet_plan,
           c.city, c.customer_segment,
           CASE WHEN s.auto_pay = 1 THEN 'Enabled'
                ELSE 'Disabled' END AS auto_pay_status,
           s.monthly_fee_mad,
           CASE WHEN ch.churn_date BETWEEN @StartDate AND @EndDate
                THEN 1 ELSE 0 END AS is_churned
    FROM dbo.Subscriptions AS s
    JOIN dbo.vw_Customers_Clean AS c
        ON s.customer_id = c.customer_id
    LEFT JOIN dbo.vw_Churn_Clean AS ch
        ON s.subscription_id = ch.subscription_id
    WHERE s.start_date <= @EndDate
      AND (ch.churn_date IS NULL OR ch.churn_date >= @StartDate)
), SegmentResults AS (
    SELECT d.dimension_name, d.category,
           COUNT(*) AS customers,
           SUM(b.is_churned) AS churned_customers,
           CAST(100.0 * SUM(b.is_churned) / NULLIF(COUNT(*), 0)
                AS DECIMAL(8,2)) AS observed_churn_share_pct,
           SUM(CASE WHEN b.is_churned = 1 THEN b.monthly_fee_mad
                    ELSE 0 END) AS churned_mrr_mad
    FROM CustomerBase AS b
    CROSS APPLY (VALUES
        ('Contract Type', b.contract_type),
        ('Internet Plan', b.internet_plan),
        ('City', b.city),
        ('Auto Pay', b.auto_pay_status),
        ('Customer Segment', b.customer_segment)
    ) AS d(dimension_name, category)
    GROUP BY d.dimension_name, d.category
)
SELECT *,
       DENSE_RANK() OVER (
           PARTITION BY dimension_name
           ORDER BY observed_churn_share_pct DESC
       ) AS churn_share_rank
FROM SegmentResults
ORDER BY dimension_name, churn_share_rank, category;

-- ============================================================
-- 4. CHURN REASONS
-- ============================================================

;WITH ReasonCounts AS (
    SELECT churn_reason, COUNT(*) AS churned_customers
    FROM dbo.vw_Churn_Clean
    WHERE churn_date BETWEEN @StartDate AND @EndDate
    GROUP BY churn_reason
)
SELECT churn_reason, churned_customers,
       CAST(100.0 * churned_customers
            / NULLIF(SUM(churned_customers) OVER (), 0)
            AS DECIMAL(8,2)) AS share_of_churn_pct
FROM ReasonCounts
ORDER BY churned_customers DESC, churn_reason;

-- ============================================================
-- 5. MONTHLY CHURN AND CUSTOMER MOVEMENT
-- ============================================================

-- Opening active: started before the first day of the month and
-- had not churned before that day.
-- Monthly churn denominator and numerator use this same cohort.
-- All churn also includes cancellations among same-month new starts.
;WITH Months AS (
    SELECT @StartDate AS month_start
    UNION ALL
    SELECT DATEADD(MONTH, 1, month_start)
    FROM Months
    WHERE DATEADD(MONTH, 1, month_start) <= @EndDate
), Monthly AS (
    SELECT m.month_start,
           SUM(CASE
               WHEN s.start_date < m.month_start
                AND (ch.churn_date IS NULL OR ch.churn_date >= m.month_start)
               THEN 1 ELSE 0 END) AS opening_active,
           SUM(CASE
               WHEN s.start_date >= m.month_start
                AND s.start_date < DATEADD(MONTH, 1, m.month_start)
               THEN 1 ELSE 0 END) AS new_subscriptions,
           SUM(CASE
               WHEN ch.churn_date >= m.month_start
                AND ch.churn_date < DATEADD(MONTH, 1, m.month_start)
               THEN 1 ELSE 0 END) AS all_churn,
           SUM(CASE
               WHEN s.start_date < m.month_start
                AND ch.churn_date >= m.month_start
                AND ch.churn_date < DATEADD(MONTH, 1, m.month_start)
               THEN 1 ELSE 0 END) AS churn_from_opening,
           SUM(CASE
               WHEN s.start_date < DATEADD(MONTH, 1, m.month_start)
                AND (ch.churn_date IS NULL OR
                    ch.churn_date >= DATEADD(MONTH, 1, m.month_start))
               THEN 1 ELSE 0 END) AS closing_active,
           SUM(CASE
               WHEN ch.churn_date >= m.month_start
                AND ch.churn_date < DATEADD(MONTH, 1, m.month_start)
               THEN s.monthly_fee_mad ELSE 0 END) AS churned_mrr_mad
    FROM Months AS m
    CROSS JOIN dbo.Subscriptions AS s
    LEFT JOIN dbo.vw_Churn_Clean AS ch
        ON s.subscription_id = ch.subscription_id
    GROUP BY m.month_start
)
SELECT month_start, opening_active, new_subscriptions,
       all_churn, churn_from_opening, closing_active,
       CAST(100.0 * churn_from_opening / NULLIF(opening_active, 0)
            AS DECIMAL(8,2)) AS monthly_churn_rate_pct,
       churned_mrr_mad,
       opening_active + new_subscriptions - all_churn
           - closing_active AS customer_reconciliation_difference
FROM Monthly
ORDER BY month_start
OPTION (MAXRECURSION 100);

-- Reconciliation difference should be 0 for every month.

-- ============================================================
-- 6. MONTHLY FINANCIAL TREND AND MONTH-OVER-MONTH GROWTH
-- ============================================================

-- Billed amount is grouped by invoice date.
-- Cash is grouped by actual payment date.
;WITH Months AS (
    SELECT @StartDate AS month_start
    UNION ALL
    SELECT DATEADD(MONTH, 1, month_start)
    FROM Months
    WHERE DATEADD(MONTH, 1, month_start) <= @EndDate
), Billed AS (
    SELECT DATEFROMPARTS(YEAR(invoice_date), MONTH(invoice_date), 1)
           AS month_start,
           SUM(invoice_amount_mad) AS billed_mad,
           SUM(invoice_amount_mad - amount_paid_mad)
           AS outstanding_on_invoices_mad
    FROM dbo.vw_Payments_Clean
    WHERE invoice_date BETWEEN @StartDate AND @EndDate
    GROUP BY DATEFROMPARTS(YEAR(invoice_date), MONTH(invoice_date), 1)
), Cash AS (
    SELECT DATEFROMPARTS(YEAR(payment_date), MONTH(payment_date), 1)
           AS month_start,
           SUM(amount_paid_mad) AS cash_collected_mad
    FROM dbo.vw_Payments_Clean
    WHERE payment_date BETWEEN @StartDate AND @EndDate
    GROUP BY DATEFROMPARTS(YEAR(payment_date), MONTH(payment_date), 1)
), Trend AS (
    SELECT m.month_start,
           COALESCE(b.billed_mad, 0) AS billed_mad,
           COALESCE(b.outstanding_on_invoices_mad, 0)
               AS outstanding_on_invoices_mad,
           COALESCE(c.cash_collected_mad, 0) AS cash_collected_mad
    FROM Months AS m
    LEFT JOIN Billed AS b ON m.month_start = b.month_start
    LEFT JOIN Cash AS c ON m.month_start = c.month_start
), WithPrevious AS (
    SELECT *,
           LAG(cash_collected_mad) OVER (ORDER BY month_start)
               AS previous_month_cash_mad
    FROM Trend
)
SELECT month_start, billed_mad, cash_collected_mad,
       outstanding_on_invoices_mad,
       previous_month_cash_mad,
       CAST(100.0 * (cash_collected_mad - previous_month_cash_mad)
            / NULLIF(previous_month_cash_mad, 0) AS DECIMAL(10,2))
           AS cash_mom_growth_pct
FROM WithPrevious
ORDER BY month_start
OPTION (MAXRECURSION 100);

-- Outstanding grouped by invoice month is the balance remaining
-- as of the snapshot date, not the historical month-end balance.

-- ============================================================
-- 7. MRR LOST BY CONTRACT AND YEAR
-- ============================================================

SELECT YEAR(ch.churn_date) AS churn_year,
       s.contract_type, COUNT(*) AS churned_customers,
       SUM(s.monthly_fee_mad) AS churned_mrr_mad,
       CAST(AVG(s.monthly_fee_mad) AS DECIMAL(12,2))
           AS average_monthly_fee_lost_mad
FROM dbo.vw_Churn_Clean AS ch
JOIN dbo.Subscriptions AS s
    ON ch.subscription_id = s.subscription_id
WHERE ch.churn_date BETWEEN @StartDate AND @EndDate
GROUP BY YEAR(ch.churn_date), s.contract_type
ORDER BY churn_year, churned_mrr_mad DESC;

-- ============================================================
-- 8. TENURE ANALYSIS: FIXED OPENING COHORT
-- ============================================================

-- Tenure is measured on 2024-01-01, before the observation window.
-- Only subscriptions already active at the start are included.
;WITH OpeningCohort AS (
    SELECT s.subscription_id,
           CASE
               WHEN s.start_date > DATEADD(MONTH, -6, @StartDate)
                   THEN 'Under 6 months'
               WHEN s.start_date > DATEADD(MONTH, -12, @StartDate)
                   THEN '6 to under 12 months'
               WHEN s.start_date > DATEADD(MONTH, -24, @StartDate)
                   THEN '12 to under 24 months'
               ELSE '24+ months'
           END AS tenure_group,
           CASE
               WHEN s.start_date > DATEADD(MONTH, -6, @StartDate) THEN 1
               WHEN s.start_date > DATEADD(MONTH, -12, @StartDate) THEN 2
               WHEN s.start_date > DATEADD(MONTH, -24, @StartDate) THEN 3
               ELSE 4
           END AS tenure_sort,
           CASE WHEN ch.churn_date BETWEEN @StartDate AND @EndDate
                THEN 1 ELSE 0 END AS is_churned
    FROM dbo.Subscriptions AS s
    LEFT JOIN dbo.vw_Churn_Clean AS ch
        ON s.subscription_id = ch.subscription_id
    WHERE s.start_date < @StartDate
      AND (ch.churn_date IS NULL OR ch.churn_date >= @StartDate)
)
SELECT tenure_group, COUNT(*) AS opening_customers,
       SUM(is_churned) AS churned_customers,
       CAST(100.0 * SUM(is_churned) / NULLIF(COUNT(*), 0)
            AS DECIMAL(8,2)) AS observed_churn_share_pct
FROM OpeningCohort
GROUP BY tenure_group, tenure_sort
ORDER BY tenure_sort;

-- ============================================================
-- 9. SIX-MONTH CHURN BY START QUARTER (COHORT ANALYSIS)
-- ============================================================

-- Include only starts with a complete six-month observation horizon.
-- All cohorts therefore have the same maximum follow-up duration.
;WITH EligibleCohort AS (
    SELECT s.subscription_id,
           DATEFROMPARTS(YEAR(s.start_date),
               (DATEPART(QUARTER, s.start_date) - 1) * 3 + 1, 1)
               AS cohort_quarter_start,
           CASE WHEN ch.churn_date >= s.start_date
                     AND ch.churn_date <= DATEADD(MONTH, 6, s.start_date)
                THEN 1 ELSE 0 END AS churned_within_six_months
    FROM dbo.Subscriptions AS s
    LEFT JOIN dbo.vw_Churn_Clean AS ch
        ON s.subscription_id = ch.subscription_id
    WHERE s.start_date >= @StartDate
      AND DATEADD(MONTH, 6, s.start_date) <= @EndDate
)
SELECT cohort_quarter_start,
       COUNT(*) AS eligible_subscriptions,
       SUM(churned_within_six_months) AS churned_within_six_months,
       CAST(100.0 * SUM(churned_within_six_months)
            / NULLIF(COUNT(*), 0) AS DECIMAL(8,2))
           AS six_month_churn_pct
FROM EligibleCohort
GROUP BY cohort_quarter_start
ORDER BY cohort_quarter_start;

-- ============================================================
-- 10. PAYMENT METHOD AND SUBSEQUENT CHURN
-- ============================================================

-- Use the latest known method from paid invoices in Jan-Mar 2024
-- for customers active at the April 1 baseline. Follow their churn
-- from April 1, 2024 to December 31, 2025. This avoids using payments
-- made after churn to define the comparison group.
;WITH BaselineCustomers AS (
    SELECT s.subscription_id, ch.churn_date
    FROM dbo.Subscriptions AS s
    LEFT JOIN dbo.vw_Churn_Clean AS ch
        ON s.subscription_id = ch.subscription_id
    WHERE s.start_date < @BaselineDate
      AND (ch.churn_date IS NULL OR ch.churn_date >= @BaselineDate)
), RankedPaymentMethods AS (
    SELECT p.subscription_id, p.payment_method,
           ROW_NUMBER() OVER (
               PARTITION BY p.subscription_id
               ORDER BY p.payment_date DESC, p.payment_id DESC
           ) AS rn
    FROM dbo.vw_Payments_Clean AS p
    WHERE p.payment_date >= @StartDate
      AND p.payment_date < @BaselineDate
      AND p.amount_paid_mad > 0
      AND p.payment_method NOT IN ('Unknown', 'Not Applicable')
), MethodGroups AS (
    SELECT COALESCE(p.payment_method, 'NO OBSERVED METHOD')
           AS baseline_payment_method,
           CASE WHEN b.churn_date BETWEEN @BaselineDate AND @EndDate
                THEN 1 ELSE 0 END AS is_churned
    FROM BaselineCustomers AS b
    LEFT JOIN RankedPaymentMethods AS p
        ON b.subscription_id = p.subscription_id AND p.rn = 1
)
SELECT baseline_payment_method,
       COUNT(*) AS baseline_customers,
       SUM(is_churned) AS subsequent_churned_customers,
       CAST(100.0 * SUM(is_churned) / NULLIF(COUNT(*), 0)
            AS DECIMAL(8,2)) AS subsequent_churn_share_pct
FROM MethodGroups
GROUP BY baseline_payment_method
ORDER BY subsequent_churn_share_pct DESC, baseline_payment_method;

-- End of Phase 03. All comparisons are descriptive and based on
-- synthetic data. Interpret denominators, time windows and sample sizes.
