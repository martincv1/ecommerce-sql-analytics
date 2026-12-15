-- One row per extract. The denominators differ because timestamps can be missing or reversed.
CREATE OR REPLACE TEMP VIEW logistics_overview AS
SELECT count(*) AS delivered_orders, count(is_late) AS orders_with_both_dates,
       count(*) FILTER (WHERE is_late) AS late_orders,
       100.0 * late_orders / nullif(orders_with_both_dates, 0) AS late_pct,
       count(delivery_days) AS valid_delivery_durations,
       median(delivery_days) AS median_delivery_days, quantile_disc(delivery_days, 0.90) AS p90_delivery_days,
       count(handoff_days) AS valid_handoff_durations, median(handoff_days) AS median_handoff_days,
       count(transit_days) AS valid_transit_durations, median(transit_days) AS median_transit_days,
       median(days_vs_estimate) AS median_days_vs_estimate,
       median(days_vs_estimate) FILTER (WHERE is_late) AS median_days_late
FROM business_delivery;

-- One row per observed calendar-day duration. Missing or reversed pairs are excluded.
CREATE OR REPLACE TEMP VIEW logistics_duration_distribution AS
SELECT delivery_days, count(*) AS orders
FROM business_delivery
WHERE delivery_days IS NOT NULL
GROUP BY delivery_days;

-- One row per actual-versus-estimated outcome on delivered orders, including missing date coverage.
CREATE OR REPLACE TEMP VIEW logistics_promise AS
SELECT CASE WHEN days_vs_estimate IS NULL THEN 'Missing date'
            WHEN days_vs_estimate < 0 THEN 'Early'
            WHEN days_vs_estimate = 0 THEN 'On estimated date'
            ELSE 'Late' END AS outcome,
       count(*) AS orders
FROM business_delivery
GROUP BY outcome;

-- One row per customer state. Freight is the full item freight sum per order.
CREATE OR REPLACE TEMP VIEW logistics_states AS
SELECT customer_state, count(*) AS delivered_orders,
       count(is_late) AS orders_with_both_dates, count(*) FILTER (WHERE is_late) AS late_orders,
       100.0 * late_orders / nullif(orders_with_both_dates, 0) AS late_pct,
       median(delivery_days) AS median_delivery_days, avg(freight_brl) AS avg_order_freight_brl
FROM business_delivery
GROUP BY customer_state;

-- One row per category. A multicategory order contributes once to each of its categories.
-- Freight only includes the items in the category. Order delivery outcomes can repeat across categories.
CREATE OR REPLACE TEMP VIEW logistics_categories AS
SELECT categories.category, count(*) AS delivered_orders,
       count(delivery.is_late) AS orders_with_both_dates, count(*) FILTER (WHERE delivery.is_late) AS late_orders,
       100.0 * late_orders / nullif(orders_with_both_dates, 0) AS late_pct,
       median(delivery.delivery_days) AS median_delivery_days,
       avg(categories.category_freight_brl) AS avg_category_freight_per_order_brl
FROM business_order_categories AS categories
JOIN business_delivery AS delivery USING (order_id)
GROUP BY categories.category;
