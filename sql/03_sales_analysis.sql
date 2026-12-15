-- One row for the full extract. Sales, freight and payments have separate meanings.
CREATE OR REPLACE TEMP VIEW sales_overview AS
SELECT count(*) AS registered_orders,
       count(*) FILTER (WHERE order_status = 'delivered') AS delivered_orders,
       count(merchandise_brl) FILTER (WHERE order_status = 'delivered') AS delivered_with_items,
       count(paid_brl) FILTER (WHERE order_status = 'delivered') AS delivered_with_payment,
       sum(merchandise_brl) FILTER (WHERE order_status = 'delivered') AS merchandise_brl,
       sum(freight_brl) FILTER (WHERE order_status = 'delivered') AS freight_brl,
       sum(paid_brl) FILTER (WHERE order_status = 'delivered') AS recorded_paid_brl,
       sum(merchandise_brl) FILTER (WHERE order_status = 'delivered')
           / nullif(count(*) FILTER (WHERE order_status = 'delivered'), 0) AS average_merchandise_order_brl
FROM business_orders;

-- One row per recorded order status. Delivered orders alone enter sales metrics.
CREATE OR REPLACE TEMP VIEW sales_status AS
SELECT order_status, count(*) AS registered_orders
FROM business_orders
GROUP BY order_status;

-- One row per calendar month, including an empty month if it falls within the extract.
-- Observed days measure presence of orders, so coverage is a proxy for completeness.
CREATE OR REPLACE TEMP VIEW sales_monthly AS
WITH bounds AS (
    SELECT date_trunc('month', min(order_purchase_timestamp)) AS first_month,
           date_trunc('month', max(order_purchase_timestamp)) AS last_month
    FROM business_orders
), calendar AS (
    SELECT CAST(series.month AS DATE) AS month
    FROM bounds, LATERAL generate_series(first_month, last_month, INTERVAL 1 MONTH) AS series(month)
), activity AS (
    SELECT CAST(date_trunc('month', order_purchase_timestamp) AS DATE) AS month,
           count(*) AS registered_orders,
           count(DISTINCT CAST(order_purchase_timestamp AS DATE)) AS observed_days,
           count(*) FILTER (WHERE order_status = 'delivered') AS delivered_orders,
           sum(merchandise_brl) FILTER (WHERE order_status = 'delivered') AS merchandise_brl
    FROM business_orders
    GROUP BY 1
), covered_months AS (
    SELECT calendar.month, coalesce(activity.registered_orders, 0) AS registered_orders,
           coalesce(activity.observed_days, 0) AS observed_days,
           day(last_day(calendar.month)) AS calendar_days,
           coalesce(activity.delivered_orders, 0) AS delivered_orders,
           activity.merchandise_brl,
           calendar.month BETWEEN DATE '2017-01-01' AND DATE '2018-08-01' AS in_comparison_window,
           coalesce(activity.observed_days, 0) = day(last_day(calendar.month)) AS all_days_observed
    FROM calendar
    LEFT JOIN activity USING (month)
), comparable_months AS (
    SELECT *,
           lag(merchandise_brl) OVER (ORDER BY month) AS previous_merchandise_brl,
           lag(in_comparison_window AND all_days_observed) OVER (ORDER BY month) AS previous_comparable
    FROM covered_months
)
SELECT month, registered_orders, delivered_orders, observed_days, calendar_days,
       in_comparison_window, all_days_observed, merchandise_brl,
       merchandise_brl / nullif(delivered_orders, 0) AS average_merchandise_order_brl,
       CASE WHEN in_comparison_window AND all_days_observed AND previous_comparable
            THEN 100 * (merchandise_brl - previous_merchandise_brl) / nullif(previous_merchandise_brl, 0)
       END AS merchandise_mom_pct
FROM comparable_months;
