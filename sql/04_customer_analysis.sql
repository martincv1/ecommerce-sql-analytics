-- One row per customer with at least one observed delivered order in the full extract.
CREATE OR REPLACE TEMP VIEW customer_delivered_profile AS
SELECT customer_unique_id, count(*) AS delivered_orders,
       sum(merchandise_brl) AS merchandise_brl
FROM business_orders
WHERE order_status = 'delivered'
GROUP BY customer_unique_id;

-- One row for the full extract. Repeat buying is conditional on an observed delivery.
CREATE OR REPLACE TEMP VIEW customer_overview AS
SELECT (SELECT count(DISTINCT customer_id) FROM customers) AS customer_records,
       (SELECT count(DISTINCT customer_unique_id) FROM customers) AS extract_unique_customers,
       count(*) AS delivered_customers,
       count(*) FILTER (WHERE delivered_orders >= 2) AS repeat_customers,
       100.0 * repeat_customers / nullif(delivered_customers, 0) AS repeat_customer_pct,
       avg(delivered_orders) FILTER (WHERE delivered_orders >= 2) AS mean_orders_per_repeat_customer,
       median(merchandise_brl) AS median_customer_merchandise_brl,
       quantile_disc(merchandise_brl, 0.90) AS p90_customer_merchandise_brl
FROM customer_delivered_profile;

-- One row per observed delivered-order frequency.
CREATE OR REPLACE TEMP VIEW customer_frequency AS
SELECT delivered_orders, count(*) AS customers,
       median(merchandise_brl) AS median_customer_merchandise_brl
FROM customer_delivered_profile
GROUP BY delivered_orders;

-- One row per destination state. A customer may buy in more than one state.
CREATE OR REPLACE TEMP VIEW customer_states AS
SELECT customer_state, count(*) AS delivered_orders,
       count(DISTINCT customer_unique_id) AS delivered_customers,
       sum(merchandise_brl) AS merchandise_brl
FROM business_orders
WHERE order_status = 'delivered'
GROUP BY customer_state;
