-- One row per Monday-start week in the Phase 1 comparison window.
-- The amount is the item price recorded at purchase, regardless of final order status.
WITH calendar AS (
    SELECT week_start::DATE AS week_start
    FROM generate_series(
        date_trunc('week', DATE '2017-01-01'),
        date_trunc('week', DATE '2018-08-31'),
        INTERVAL 1 WEEK
    ) AS weeks(week_start)
), weekly_orders AS (
    SELECT date_trunc('week', order_purchase_timestamp)::DATE AS week_start,
           count(DISTINCT order_purchase_timestamp::DATE) AS observed_days,
           sum(merchandise_brl) AS merchandise_brl
    FROM business_orders
    WHERE order_purchase_timestamp >= DATE '2017-01-01'
      AND order_purchase_timestamp < DATE '2018-09-01'
    GROUP BY 1
)
SELECT calendar.week_start,
       coalesce(weekly_orders.observed_days, 0) AS observed_days,
       coalesce(weekly_orders.merchandise_brl, 0) AS merchandise_brl
FROM calendar
LEFT JOIN weekly_orders USING (week_start)
ORDER BY week_start;
