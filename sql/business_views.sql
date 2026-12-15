-- Run once per connection before the business analysis scripts.
-- Source grains are preserved. Status and cohort filters belong in the analysis views.

-- One row per item. Dimension keys were validated in the quality audit.
CREATE OR REPLACE TEMP VIEW business_items AS
SELECT items.order_id, items.order_item_id, items.product_id, items.seller_id,
       orders.order_status, sellers.seller_state,
       coalesce(translation.product_category_name_english,
                products.product_category_name, 'Uncategorized') AS category,
       items.price, items.freight_value
FROM order_items AS items
JOIN orders USING (order_id)
JOIN products USING (product_id)
JOIN sellers USING (seller_id)
LEFT JOIN product_category_translation AS translation USING (product_category_name);

-- One row per order. Missing child records leave a NULL amount.
CREATE OR REPLACE TEMP VIEW business_orders AS
WITH items AS (
    SELECT order_id, count(*) AS item_count,
           sum(price) AS merchandise_brl, sum(freight_value) AS freight_brl
    FROM order_items
    GROUP BY order_id
), payments AS (
    SELECT order_id, sum(payment_value) AS paid_brl
    FROM order_payments
    GROUP BY order_id
)
SELECT orders.*, customers.customer_unique_id, customers.customer_state,
       items.item_count, items.merchandise_brl, items.freight_brl, payments.paid_brl
FROM orders
JOIN customers USING (customer_id)
LEFT JOIN items USING (order_id)
LEFT JOIN payments USING (order_id);

-- One row per order and category. Item amounts belong only to their own category.
CREATE OR REPLACE TEMP VIEW business_order_categories AS
SELECT order_id, category, count(*) AS category_items,
       sum(price) AS category_merchandise_brl, sum(freight_value) AS category_freight_brl
FROM business_items
GROUP BY order_id, category;

-- At most one answered review per order. The composite review key makes ties deterministic.
CREATE OR REPLACE TEMP VIEW business_latest_reviews AS
SELECT order_id, review_id, review_score, review_answer_timestamp
FROM order_reviews
WHERE review_answer_timestamp IS NOT NULL
QUALIFY row_number() OVER (
    PARTITION BY order_id
    ORDER BY review_answer_timestamp DESC, review_creation_date DESC NULLS LAST, review_id ASC
) = 1;

-- One row per delivered order. Each duration requires its own valid timestamp pair.
CREATE OR REPLACE TEMP VIEW business_delivery AS
SELECT business_orders.*,
       CASE WHEN order_delivered_customer_date >= order_purchase_timestamp
            THEN date_diff('day', order_purchase_timestamp, order_delivered_customer_date)
       END AS delivery_days,
       CASE WHEN order_delivered_carrier_date >= order_purchase_timestamp
            THEN date_diff('day', order_purchase_timestamp, order_delivered_carrier_date)
       END AS handoff_days,
       CASE WHEN order_delivered_customer_date >= order_delivered_carrier_date
            THEN date_diff('day', order_delivered_carrier_date, order_delivered_customer_date)
       END AS transit_days,
       date_diff('day', order_estimated_delivery_date, order_delivered_customer_date) AS days_vs_estimate,
       CAST(order_delivered_customer_date AS DATE) > CAST(order_estimated_delivery_date AS DATE) AS is_late
FROM business_orders
WHERE order_status = 'delivered';
