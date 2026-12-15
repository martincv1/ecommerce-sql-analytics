-- Source tables preserve the original rows and column names.
-- Postal prefixes are identifiers, and BRL amounts use fixed-point decimals.
CREATE OR REPLACE TABLE customers AS
SELECT *
FROM read_csv(
    'data/olist_customers_dataset.csv', header = true, delim = ',',
    columns = {
        'customer_id': 'VARCHAR',
        'customer_unique_id': 'VARCHAR',
        'customer_zip_code_prefix': 'VARCHAR',
        'customer_city': 'VARCHAR',
        'customer_state': 'VARCHAR'
    }
);

CREATE OR REPLACE TABLE geolocation AS
SELECT *
FROM read_csv(
    'data/olist_geolocation_dataset.csv', header = true, delim = ',',
    columns = {
        'geolocation_zip_code_prefix': 'VARCHAR',
        'geolocation_lat': 'DOUBLE',
        'geolocation_lng': 'DOUBLE',
        'geolocation_city': 'VARCHAR',
        'geolocation_state': 'VARCHAR'
    }
);

CREATE OR REPLACE TABLE orders AS
SELECT *
FROM read_csv(
    'data/olist_orders_dataset.csv', header = true, delim = ',',
    columns = {
        'order_id': 'VARCHAR',
        'customer_id': 'VARCHAR',
        'order_status': 'VARCHAR',
        'order_purchase_timestamp': 'TIMESTAMP',
        'order_approved_at': 'TIMESTAMP',
        'order_delivered_carrier_date': 'TIMESTAMP',
        'order_delivered_customer_date': 'TIMESTAMP',
        'order_estimated_delivery_date': 'TIMESTAMP'
    }
);

CREATE OR REPLACE TABLE order_items AS
SELECT *
FROM read_csv(
    'data/olist_order_items_dataset.csv', header = true, delim = ',',
    columns = {
        'order_id': 'VARCHAR',
        'order_item_id': 'INTEGER',
        'product_id': 'VARCHAR',
        'seller_id': 'VARCHAR',
        'shipping_limit_date': 'TIMESTAMP',
        'price': 'DECIMAL(12,2)',
        'freight_value': 'DECIMAL(12,2)'
    }
);

CREATE OR REPLACE TABLE order_payments AS
SELECT *
FROM read_csv(
    'data/olist_order_payments_dataset.csv', header = true, delim = ',',
    columns = {
        'order_id': 'VARCHAR',
        'payment_sequential': 'INTEGER',
        'payment_type': 'VARCHAR',
        'payment_installments': 'INTEGER',
        'payment_value': 'DECIMAL(12,2)'
    }
);

CREATE OR REPLACE TABLE order_reviews AS
SELECT *
FROM read_csv(
    'data/olist_order_reviews_dataset.csv', header = true, delim = ',',
    columns = {
        'review_id': 'VARCHAR',
        'order_id': 'VARCHAR',
        'review_score': 'INTEGER',
        'review_comment_title': 'VARCHAR',
        'review_comment_message': 'VARCHAR',
        'review_creation_date': 'TIMESTAMP',
        'review_answer_timestamp': 'TIMESTAMP'
    }
);

CREATE OR REPLACE TABLE products AS
SELECT *
FROM read_csv(
    'data/olist_products_dataset.csv', header = true, delim = ',',
    columns = {
        'product_id': 'VARCHAR',
        'product_category_name': 'VARCHAR',
        'product_name_lenght': 'INTEGER',
        'product_description_lenght': 'INTEGER',
        'product_photos_qty': 'INTEGER',
        'product_weight_g': 'INTEGER',
        'product_length_cm': 'INTEGER',
        'product_height_cm': 'INTEGER',
        'product_width_cm': 'INTEGER'
    }
);

CREATE OR REPLACE TABLE sellers AS
SELECT *
FROM read_csv(
    'data/olist_sellers_dataset.csv', header = true, delim = ',',
    columns = {
        'seller_id': 'VARCHAR',
        'seller_zip_code_prefix': 'VARCHAR',
        'seller_city': 'VARCHAR',
        'seller_state': 'VARCHAR'
    }
);

CREATE OR REPLACE TABLE product_category_translation AS
SELECT *
FROM read_csv(
    'data/product_category_name_translation.csv', header = true, delim = ',',
    columns = {
        'product_category_name': 'VARCHAR',
        'product_category_name_english': 'VARCHAR'
    }
);
