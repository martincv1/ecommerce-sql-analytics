-- One row per category. All item and monetary metrics use delivered orders.
CREATE OR REPLACE TEMP VIEW product_categories AS
WITH totals AS (
    SELECT category, count(*) AS items, count(DISTINCT order_id) AS orders,
           count(DISTINCT product_id) AS products, sum(price) AS merchandise_brl,
           quantile_disc(price, 0.25) AS price_p25_brl, median(price) AS median_price_brl,
           quantile_disc(price, 0.75) AS price_p75_brl
    FROM business_items
    WHERE order_status = 'delivered'
    GROUP BY category
)
SELECT *, row_number() OVER (ORDER BY merchandise_brl DESC, category) AS sales_rank,
       100.0 * merchandise_brl / nullif(sum(merchandise_brl) OVER (), 0) AS merchandise_share_pct
FROM totals;

-- One row per product, with a deterministic sort order for tied volumes.
CREATE OR REPLACE TEMP VIEW product_volume AS
SELECT product_id, category, count(*) AS items,
       count(DISTINCT order_id) AS orders, sum(price) AS merchandise_brl
FROM business_items
WHERE order_status = 'delivered'
GROUP BY product_id, category;

-- One row per seller with at least one item in a delivered order.
CREATE OR REPLACE TEMP VIEW seller_performance AS
WITH totals AS (
    SELECT seller_id, seller_state, count(*) AS items, count(DISTINCT order_id) AS orders,
           sum(price) AS merchandise_brl, median(price) AS median_price_brl
    FROM business_items
    WHERE order_status = 'delivered'
    GROUP BY seller_id, seller_state
)
SELECT *, row_number() OVER (ORDER BY merchandise_brl DESC, seller_id) AS sales_rank,
       100.0 * merchandise_brl / nullif(sum(merchandise_brl) OVER (), 0) AS merchandise_share_pct
FROM totals;

-- One row per full-extract concentration summary.
CREATE OR REPLACE TEMP VIEW product_seller_concentration AS
SELECT
    (SELECT count(*) FROM product_categories) AS categories,
    (SELECT sum(merchandise_share_pct) FROM product_categories WHERE sales_rank <= 10) AS top_10_category_share_pct,
    count(*) AS active_sellers,
    sum(merchandise_share_pct) FILTER (WHERE sales_rank <= 10) AS top_10_seller_share_pct,
    sum(merchandise_share_pct) FILTER (WHERE sales_rank <= 100) AS top_100_seller_share_pct
FROM seller_performance;
