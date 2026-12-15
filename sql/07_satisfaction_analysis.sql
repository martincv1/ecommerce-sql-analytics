-- One row per delivered order. A missing selected review remains NULL.
CREATE OR REPLACE TEMP VIEW satisfaction_orders AS
SELECT delivery.*, review.review_score
FROM business_delivery AS delivery
LEFT JOIN business_latest_reviews AS review USING (order_id);

-- One row per extract, including orders outside the delivered cohort for coverage context.
CREATE OR REPLACE TEMP VIEW satisfaction_overview AS
SELECT (SELECT count(*) FROM order_reviews) AS raw_reviews,
       (SELECT count(*) FROM business_latest_reviews) AS reviewed_orders_in_extract,
       count(*) AS delivered_orders, count(review_score) AS reviewed_delivered_orders,
       100.0 * reviewed_delivered_orders / nullif(delivered_orders, 0) AS delivered_review_coverage_pct
FROM satisfaction_orders;

-- One row per assigned review score. The percentage denominator is reviewed delivered orders.
CREATE OR REPLACE TEMP VIEW satisfaction_scores AS
SELECT review_score, count(*) AS reviewed_orders,
       100.0 * count(*) / sum(count(*)) OVER () AS reviewed_order_pct
FROM satisfaction_orders
WHERE review_score IS NOT NULL
GROUP BY review_score;

-- One row per delivery timing group. Scores use reviewed orders and coverage uses all eligible orders.
CREATE OR REPLACE TEMP VIEW satisfaction_by_timeliness AS
SELECT CASE WHEN is_late IS NULL THEN 'Missing date'
            WHEN is_late THEN 'Late' ELSE 'On time or early' END AS delivery_group,
       count(*) AS delivered_orders, count(review_score) AS reviewed_orders,
       100.0 * reviewed_orders / nullif(delivered_orders, 0) AS review_coverage_pct,
       avg(review_score) AS mean_score,
       100.0 * count(*) FILTER (WHERE review_score <= 2) / nullif(reviewed_orders, 0) AS low_score_pct
FROM satisfaction_orders
GROUP BY delivery_group;

-- One row per category. Category scores describe the order, including orders with other categories.
CREATE OR REPLACE TEMP VIEW satisfaction_categories AS
SELECT categories.category, count(*) AS delivered_orders, count(orders.review_score) AS reviewed_orders,
       100.0 * reviewed_orders / nullif(delivered_orders, 0) AS review_coverage_pct,
       avg(orders.review_score) AS mean_score,
       100.0 * count(*) FILTER (WHERE orders.review_score <= 2) / nullif(reviewed_orders, 0) AS low_score_pct
FROM business_order_categories AS categories
JOIN satisfaction_orders AS orders USING (order_id)
GROUP BY categories.category;

-- One row per fixed group within each factor. These are unadjusted order-level comparisons.
CREATE OR REPLACE TEMP VIEW satisfaction_order_characteristics AS
WITH characteristics AS (
    SELECT review_score,
           CASE WHEN merchandise_brl IS NULL THEN 'Missing'
                WHEN merchandise_brl < 50 THEN 'Under 50'
                WHEN merchandise_brl < 150 THEN '50 to under 150'
                WHEN merchandise_brl < 300 THEN '150 to under 300'
                ELSE '300 or more' END AS merchandise_group,
           CASE WHEN freight_brl IS NULL THEN 'Missing'
                WHEN freight_brl = 0 THEN 'Zero'
                WHEN freight_brl < 20 THEN 'Above 0 to under 20'
                WHEN freight_brl < 50 THEN '20 to under 50'
                ELSE '50 or more' END AS freight_group,
           CASE WHEN item_count IS NULL THEN 'Missing'
                WHEN item_count = 1 THEN 'One item'
                WHEN item_count = 2 THEN 'Two items'
                ELSE 'Three or more items' END AS item_group
    FROM satisfaction_orders
), grouped AS (
    UNPIVOT characteristics
    ON merchandise_group AS merchandise_brl, freight_group AS freight_brl, item_group AS item_count
    INTO NAME factor VALUE bucket
)
SELECT factor, bucket, count(*) AS delivered_orders, count(review_score) AS reviewed_orders,
       avg(review_score) AS mean_score,
       100.0 * count(*) FILTER (WHERE review_score <= 2) / nullif(reviewed_orders, 0) AS low_score_pct
FROM grouped
GROUP BY factor, bucket;
