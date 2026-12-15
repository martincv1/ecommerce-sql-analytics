-- Run the file in one connection, then select from any audit_* view.
-- The views are temporary, and the source tables stay available as loaded.

CREATE OR REPLACE TEMP VIEW audit_table_counts AS
SELECT 'customers' AS table_name, count(*) AS row_count,
       count(*) - (SELECT count(*) FROM (SELECT DISTINCT * FROM customers)) AS exact_duplicate_rows
FROM customers
UNION ALL
SELECT 'geolocation' AS table_name, count(*) AS row_count,
       count(*) - (SELECT count(*) FROM (SELECT DISTINCT * FROM geolocation)) AS exact_duplicate_rows
FROM geolocation
UNION ALL
SELECT 'orders' AS table_name, count(*) AS row_count,
       count(*) - (SELECT count(*) FROM (SELECT DISTINCT * FROM orders)) AS exact_duplicate_rows
FROM orders
UNION ALL
SELECT 'order_items' AS table_name, count(*) AS row_count,
       count(*) - (SELECT count(*) FROM (SELECT DISTINCT * FROM order_items)) AS exact_duplicate_rows
FROM order_items
UNION ALL
SELECT 'order_payments' AS table_name, count(*) AS row_count,
       count(*) - (SELECT count(*) FROM (SELECT DISTINCT * FROM order_payments)) AS exact_duplicate_rows
FROM order_payments
UNION ALL
SELECT 'order_reviews' AS table_name, count(*) AS row_count,
       count(*) - (SELECT count(*) FROM (SELECT DISTINCT * FROM order_reviews)) AS exact_duplicate_rows
FROM order_reviews
UNION ALL
SELECT 'products' AS table_name, count(*) AS row_count,
       count(*) - (SELECT count(*) FROM (SELECT DISTINCT * FROM products)) AS exact_duplicate_rows
FROM products
UNION ALL
SELECT 'sellers' AS table_name, count(*) AS row_count,
       count(*) - (SELECT count(*) FROM (SELECT DISTINCT * FROM sellers)) AS exact_duplicate_rows
FROM sellers
UNION ALL
SELECT 'product_category_translation' AS table_name, count(*) AS row_count,
       count(*) - (SELECT count(*) FROM (SELECT DISTINCT * FROM product_category_translation)) AS exact_duplicate_rows
FROM product_category_translation;

CREATE OR REPLACE TEMP VIEW audit_keys AS
SELECT 'customers' AS table_name, 'customer_id' AS key_columns,
       count_if(customer_id IS NULL) AS missing_rows,
       count_if(customer_id IS NOT NULL) - count(DISTINCT customer_id)
           FILTER (WHERE customer_id IS NOT NULL) AS duplicate_key_rows
FROM customers
UNION ALL
SELECT 'orders' AS table_name, 'order_id' AS key_columns,
       count_if(order_id IS NULL) AS missing_rows,
       count_if(order_id IS NOT NULL) - count(DISTINCT order_id)
           FILTER (WHERE order_id IS NOT NULL) AS duplicate_key_rows
FROM orders
UNION ALL
SELECT 'order_items' AS table_name, 'order_id, order_item_id' AS key_columns,
       count_if(order_id IS NULL OR order_item_id IS NULL) AS missing_rows,
       count_if(order_id IS NOT NULL AND order_item_id IS NOT NULL) - count(DISTINCT (order_id, order_item_id))
           FILTER (WHERE order_id IS NOT NULL AND order_item_id IS NOT NULL) AS duplicate_key_rows
FROM order_items
UNION ALL
SELECT 'order_payments' AS table_name, 'order_id, payment_sequential' AS key_columns,
       count_if(order_id IS NULL OR payment_sequential IS NULL) AS missing_rows,
       count_if(order_id IS NOT NULL AND payment_sequential IS NOT NULL) - count(DISTINCT (order_id, payment_sequential))
           FILTER (WHERE order_id IS NOT NULL AND payment_sequential IS NOT NULL) AS duplicate_key_rows
FROM order_payments
UNION ALL
SELECT 'order_reviews' AS table_name, 'order_id, review_id' AS key_columns,
       count_if(order_id IS NULL OR review_id IS NULL) AS missing_rows,
       count_if(order_id IS NOT NULL AND review_id IS NOT NULL) - count(DISTINCT (order_id, review_id))
           FILTER (WHERE order_id IS NOT NULL AND review_id IS NOT NULL) AS duplicate_key_rows
FROM order_reviews
UNION ALL
SELECT 'products' AS table_name, 'product_id' AS key_columns,
       count_if(product_id IS NULL) AS missing_rows,
       count_if(product_id IS NOT NULL) - count(DISTINCT product_id)
           FILTER (WHERE product_id IS NOT NULL) AS duplicate_key_rows
FROM products
UNION ALL
SELECT 'sellers' AS table_name, 'seller_id' AS key_columns,
       count_if(seller_id IS NULL) AS missing_rows,
       count_if(seller_id IS NOT NULL) - count(DISTINCT seller_id)
           FILTER (WHERE seller_id IS NOT NULL) AS duplicate_key_rows
FROM sellers
UNION ALL
SELECT 'product_category_translation' AS table_name, 'product_category_name' AS key_columns,
       count_if(product_category_name IS NULL) AS missing_rows,
       count_if(product_category_name IS NOT NULL) - count(DISTINCT product_category_name)
           FILTER (WHERE product_category_name IS NOT NULL) AS duplicate_key_rows
FROM product_category_translation;

CREATE OR REPLACE TEMP VIEW audit_relationships AS
SELECT 'orders' AS child_table, 'customers' AS parent_table, 'customer_id' AS key_column,
       count(*) AS unmatched_non_null_rows
FROM orders
ANTI JOIN customers USING (customer_id)
WHERE orders.customer_id IS NOT NULL
UNION ALL
SELECT 'order_items' AS child_table, 'orders' AS parent_table, 'order_id' AS key_column,
       count(*) AS unmatched_non_null_rows
FROM order_items
ANTI JOIN orders USING (order_id)
WHERE order_items.order_id IS NOT NULL
UNION ALL
SELECT 'order_items' AS child_table, 'products' AS parent_table, 'product_id' AS key_column,
       count(*) AS unmatched_non_null_rows
FROM order_items
ANTI JOIN products USING (product_id)
WHERE order_items.product_id IS NOT NULL
UNION ALL
SELECT 'order_items' AS child_table, 'sellers' AS parent_table, 'seller_id' AS key_column,
       count(*) AS unmatched_non_null_rows
FROM order_items
ANTI JOIN sellers USING (seller_id)
WHERE order_items.seller_id IS NOT NULL
UNION ALL
SELECT 'order_payments' AS child_table, 'orders' AS parent_table, 'order_id' AS key_column,
       count(*) AS unmatched_non_null_rows
FROM order_payments
ANTI JOIN orders USING (order_id)
WHERE order_payments.order_id IS NOT NULL
UNION ALL
SELECT 'order_reviews' AS child_table, 'orders' AS parent_table, 'order_id' AS key_column,
       count(*) AS unmatched_non_null_rows
FROM order_reviews
ANTI JOIN orders USING (order_id)
WHERE order_reviews.order_id IS NOT NULL
UNION ALL
SELECT 'products' AS child_table, 'product_category_translation' AS parent_table, 'product_category_name' AS key_column,
       count(*) AS unmatched_non_null_rows
FROM products
ANTI JOIN product_category_translation USING (product_category_name)
WHERE products.product_category_name IS NOT NULL;

-- Use one row per source column. Preserve the exact DuckDB count of SQL NULLs.
CREATE OR REPLACE TEMP VIEW audit_missing_values AS
SELECT 'customers' AS table_name, unnest(['customer_id', 'customer_unique_id', 'customer_zip_code_prefix', 'customer_city', 'customer_state']) AS column_name,
       unnest([
           count(*) - count(customer_id),
           count(*) - count(customer_unique_id),
           count(*) - count(customer_zip_code_prefix),
           count(*) - count(customer_city),
           count(*) - count(customer_state)
       ]) AS missing_rows
FROM customers
UNION ALL
SELECT 'geolocation' AS table_name, unnest(['geolocation_zip_code_prefix', 'geolocation_lat', 'geolocation_lng', 'geolocation_city', 'geolocation_state']) AS column_name,
       unnest([
           count(*) - count(geolocation_zip_code_prefix),
           count(*) - count(geolocation_lat),
           count(*) - count(geolocation_lng),
           count(*) - count(geolocation_city),
           count(*) - count(geolocation_state)
       ]) AS missing_rows
FROM geolocation
UNION ALL
SELECT 'orders' AS table_name, unnest(['order_id', 'customer_id', 'order_status', 'order_purchase_timestamp', 'order_approved_at', 'order_delivered_carrier_date', 'order_delivered_customer_date', 'order_estimated_delivery_date']) AS column_name,
       unnest([
           count(*) - count(order_id),
           count(*) - count(customer_id),
           count(*) - count(order_status),
           count(*) - count(order_purchase_timestamp),
           count(*) - count(order_approved_at),
           count(*) - count(order_delivered_carrier_date),
           count(*) - count(order_delivered_customer_date),
           count(*) - count(order_estimated_delivery_date)
       ]) AS missing_rows
FROM orders
UNION ALL
SELECT 'order_items' AS table_name, unnest(['order_id', 'order_item_id', 'product_id', 'seller_id', 'shipping_limit_date', 'price', 'freight_value']) AS column_name,
       unnest([
           count(*) - count(order_id),
           count(*) - count(order_item_id),
           count(*) - count(product_id),
           count(*) - count(seller_id),
           count(*) - count(shipping_limit_date),
           count(*) - count(price),
           count(*) - count(freight_value)
       ]) AS missing_rows
FROM order_items
UNION ALL
SELECT 'order_payments' AS table_name, unnest(['order_id', 'payment_sequential', 'payment_type', 'payment_installments', 'payment_value']) AS column_name,
       unnest([
           count(*) - count(order_id),
           count(*) - count(payment_sequential),
           count(*) - count(payment_type),
           count(*) - count(payment_installments),
           count(*) - count(payment_value)
       ]) AS missing_rows
FROM order_payments
UNION ALL
SELECT 'order_reviews' AS table_name, unnest(['review_id', 'order_id', 'review_score', 'review_comment_title', 'review_comment_message', 'review_creation_date', 'review_answer_timestamp']) AS column_name,
       unnest([
           count(*) - count(review_id),
           count(*) - count(order_id),
           count(*) - count(review_score),
           count(*) - count(review_comment_title),
           count(*) - count(review_comment_message),
           count(*) - count(review_creation_date),
           count(*) - count(review_answer_timestamp)
       ]) AS missing_rows
FROM order_reviews
UNION ALL
SELECT 'products' AS table_name, unnest(['product_id', 'product_category_name', 'product_name_lenght', 'product_description_lenght', 'product_photos_qty', 'product_weight_g', 'product_length_cm', 'product_height_cm', 'product_width_cm']) AS column_name,
       unnest([
           count(*) - count(product_id),
           count(*) - count(product_category_name),
           count(*) - count(product_name_lenght),
           count(*) - count(product_description_lenght),
           count(*) - count(product_photos_qty),
           count(*) - count(product_weight_g),
           count(*) - count(product_length_cm),
           count(*) - count(product_height_cm),
           count(*) - count(product_width_cm)
       ]) AS missing_rows
FROM products
UNION ALL
SELECT 'sellers' AS table_name, unnest(['seller_id', 'seller_zip_code_prefix', 'seller_city', 'seller_state']) AS column_name,
       unnest([
           count(*) - count(seller_id),
           count(*) - count(seller_zip_code_prefix),
           count(*) - count(seller_city),
           count(*) - count(seller_state)
       ]) AS missing_rows
FROM sellers
UNION ALL
SELECT 'product_category_translation' AS table_name, unnest(['product_category_name', 'product_category_name_english']) AS column_name,
       unnest([
           count(*) - count(product_category_name),
           count(*) - count(product_category_name_english)
       ]) AS missing_rows
FROM product_category_translation;

CREATE OR REPLACE TEMP VIEW audit_numeric_distribution AS
SELECT 'order_items' AS table_name, 'price' AS column_name, count(price) AS observed_rows,
       min(price) AS minimum, quantile_disc(price, 0.01) AS p01, median(price) AS median,
       quantile_disc(price, 0.99) AS p99, max(price) AS maximum,
       count_if(price < 0) AS negative_rows, count_if(price = 0) AS zero_rows
FROM order_items
UNION ALL
SELECT 'order_items' AS table_name, 'freight_value' AS column_name, count(freight_value) AS observed_rows,
       min(freight_value) AS minimum, quantile_disc(freight_value, 0.01) AS p01, median(freight_value) AS median,
       quantile_disc(freight_value, 0.99) AS p99, max(freight_value) AS maximum,
       count_if(freight_value < 0) AS negative_rows, count_if(freight_value = 0) AS zero_rows
FROM order_items
UNION ALL
SELECT 'order_payments' AS table_name, 'payment_value' AS column_name, count(payment_value) AS observed_rows,
       min(payment_value) AS minimum, quantile_disc(payment_value, 0.01) AS p01, median(payment_value) AS median,
       quantile_disc(payment_value, 0.99) AS p99, max(payment_value) AS maximum,
       count_if(payment_value < 0) AS negative_rows, count_if(payment_value = 0) AS zero_rows
FROM order_payments
UNION ALL
SELECT 'order_payments' AS table_name, 'payment_installments' AS column_name, count(payment_installments) AS observed_rows,
       min(payment_installments) AS minimum, quantile_disc(payment_installments, 0.01) AS p01, median(payment_installments) AS median,
       quantile_disc(payment_installments, 0.99) AS p99, max(payment_installments) AS maximum,
       count_if(payment_installments < 0) AS negative_rows, count_if(payment_installments = 0) AS zero_rows
FROM order_payments
UNION ALL
SELECT 'products' AS table_name, 'product_weight_g' AS column_name, count(product_weight_g) AS observed_rows,
       min(product_weight_g) AS minimum, quantile_disc(product_weight_g, 0.01) AS p01, median(product_weight_g) AS median,
       quantile_disc(product_weight_g, 0.99) AS p99, max(product_weight_g) AS maximum,
       count_if(product_weight_g < 0) AS negative_rows, count_if(product_weight_g = 0) AS zero_rows
FROM products
UNION ALL
SELECT 'products' AS table_name, 'product_length_cm' AS column_name, count(product_length_cm) AS observed_rows,
       min(product_length_cm) AS minimum, quantile_disc(product_length_cm, 0.01) AS p01, median(product_length_cm) AS median,
       quantile_disc(product_length_cm, 0.99) AS p99, max(product_length_cm) AS maximum,
       count_if(product_length_cm < 0) AS negative_rows, count_if(product_length_cm = 0) AS zero_rows
FROM products
UNION ALL
SELECT 'products' AS table_name, 'product_height_cm' AS column_name, count(product_height_cm) AS observed_rows,
       min(product_height_cm) AS minimum, quantile_disc(product_height_cm, 0.01) AS p01, median(product_height_cm) AS median,
       quantile_disc(product_height_cm, 0.99) AS p99, max(product_height_cm) AS maximum,
       count_if(product_height_cm < 0) AS negative_rows, count_if(product_height_cm = 0) AS zero_rows
FROM products
UNION ALL
SELECT 'products' AS table_name, 'product_width_cm' AS column_name, count(product_width_cm) AS observed_rows,
       min(product_width_cm) AS minimum, quantile_disc(product_width_cm, 0.01) AS p01, median(product_width_cm) AS median,
       quantile_disc(product_width_cm, 0.99) AS p99, max(product_width_cm) AS maximum,
       count_if(product_width_cm < 0) AS negative_rows, count_if(product_width_cm = 0) AS zero_rows
FROM products
UNION ALL
SELECT 'order_reviews' AS table_name, 'review_score' AS column_name, count(review_score) AS observed_rows,
       min(review_score) AS minimum, quantile_disc(review_score, 0.01) AS p01, median(review_score) AS median,
       quantile_disc(review_score, 0.99) AS p99, max(review_score) AS maximum,
       count_if(review_score < 0) AS negative_rows, count_if(review_score = 0) AS zero_rows
FROM order_reviews;

CREATE OR REPLACE TEMP VIEW audit_temporal_consistency AS
SELECT count_if(order_approved_at < order_purchase_timestamp) AS approved_before_purchase,
       count_if(order_delivered_carrier_date < order_purchase_timestamp) AS shipped_before_purchase,
       count_if(order_delivered_carrier_date < order_approved_at) AS shipped_before_approval,
       count_if(order_delivered_customer_date < order_purchase_timestamp) AS delivered_before_purchase,
       count_if(order_delivered_customer_date < order_delivered_carrier_date) AS delivered_before_shipping,
       count_if(order_estimated_delivery_date < CAST(order_purchase_timestamp AS DATE)) AS estimated_before_purchase,
       count_if(order_status = 'delivered' AND order_delivered_customer_date IS NULL) AS delivered_missing_actual_date
FROM orders;

CREATE OR REPLACE TEMP VIEW audit_categories AS
SELECT 'order_status' AS field, order_status AS category, count(*) AS row_count FROM orders GROUP BY order_status
UNION ALL
SELECT 'payment_type', payment_type, count(*) FROM order_payments GROUP BY payment_type
UNION ALL
SELECT 'review_score', CAST(review_score AS VARCHAR), count(*) FROM order_reviews GROUP BY review_score
UNION ALL
SELECT 'customer_state', customer_state, count(*) FROM customers GROUP BY customer_state
UNION ALL
SELECT 'seller_state', seller_state, count(*) FROM sellers GROUP BY seller_state;

CREATE OR REPLACE TEMP VIEW audit_order_coverage AS
SELECT order_status, count(*) AS orders,
       count(*) FILTER (WHERE NOT EXISTS (
           SELECT 1 FROM order_items WHERE order_items.order_id = orders.order_id
       )) AS orders_without_items,
       count(*) FILTER (WHERE NOT EXISTS (
           SELECT 1 FROM order_payments WHERE order_payments.order_id = orders.order_id
       )) AS orders_without_payments,
       count(*) FILTER (WHERE NOT EXISTS (
           SELECT 1 FROM order_reviews WHERE order_reviews.order_id = orders.order_id
       )) AS orders_without_reviews
FROM orders
GROUP BY order_status;

CREATE OR REPLACE TEMP VIEW audit_untranslated_categories AS
SELECT products.product_category_name, count(*) AS products
FROM products
ANTI JOIN product_category_translation USING (product_category_name)
WHERE products.product_category_name IS NOT NULL
GROUP BY products.product_category_name;

CREATE OR REPLACE TEMP VIEW audit_identifier_cardinality AS
SELECT 'customers.customer_unique_id' AS identifier, count(*) AS row_count,
       count(DISTINCT customer_unique_id) AS distinct_values FROM customers
UNION ALL
SELECT 'order_reviews.review_id', count(*), count(DISTINCT review_id) FROM order_reviews
UNION ALL
SELECT 'geolocation.geolocation_zip_code_prefix', count(*), count(DISTINCT geolocation_zip_code_prefix)
FROM geolocation;

-- Group the one-to-many tables separately before comparing order-level amounts.
CREATE OR REPLACE TEMP VIEW audit_order_amounts AS
WITH item_totals AS (
    SELECT order_id, sum(price) AS merchandise, sum(freight_value) AS freight
    FROM order_items
    GROUP BY order_id
), payment_totals AS (
    SELECT order_id, sum(payment_value) AS paid
    FROM order_payments
    GROUP BY order_id
)
SELECT orders.order_id, merchandise, freight, paid,
       paid - (merchandise + freight) AS payment_difference
FROM orders
LEFT JOIN item_totals USING (order_id)
LEFT JOIN payment_totals USING (order_id);

CREATE OR REPLACE TEMP VIEW audit_payment_reconciliation AS
SELECT count(payment_difference) AS orders_comparable,
       count_if(payment_difference <> 0) AS orders_with_difference,
       count_if(abs(payment_difference) > 0.01) AS orders_differing_by_more_than_one_cent
FROM audit_order_amounts;

-- These counts show how raw child rows multiply when joined by order_id.
CREATE OR REPLACE TEMP VIEW audit_join_cardinality AS
SELECT (SELECT count(*) FROM orders) AS source_orders,
       (SELECT count(*) FROM audit_order_amounts) AS aggregated_order_rows,
       count(*) AS direct_join_rows
FROM orders
LEFT JOIN order_items USING (order_id)
LEFT JOIN order_payments USING (order_id)
LEFT JOIN order_reviews USING (order_id);
