-- ============================================================
-- data_quality_checks.sql
-- Investigation queries run on the raw tables BEFORE cleaning, and the
-- control queries run AFTER. Expected results are in the comments.
-- These are read-only: they change nothing.
-- ============================================================

-- ---------- raw_orders ----------
SELECT COUNT(*), COUNT(DISTINCT order_id) FROM raw_orders;            -- 99,441 = 99,441 (key is unique)

SELECT order_status, COUNT(*) FROM raw_orders
GROUP BY order_status ORDER BY COUNT(*) DESC;                          -- delivered 96,478 (97%)

SELECT COUNT(*) FROM raw_orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL;   -- 8 (excluded)

SELECT COUNT(*) FROM raw_orders
WHERE order_delivered_customer_date < order_purchase_timestamp;       -- 0
SELECT COUNT(*) FROM raw_orders
WHERE order_estimated_delivery_date < order_purchase_timestamp;       -- 0
SELECT COUNT(*) FROM raw_orders
WHERE order_purchase_timestamp > order_delivered_carrier_date;        -- 166 (kept: carrier date unused)
SELECT COUNT(*) FROM raw_orders
WHERE order_delivered_customer_date < order_delivered_carrier_date;   -- 23 (kept)

-- Definition of "late": day level versus time-of-day level
SELECT COUNT(*) FROM raw_orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
  AND date(order_delivered_customer_date) > date(order_estimated_delivery_date);   -- 6,534 (6.77% of 96,470)
SELECT COUNT(*) FROM raw_orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
  AND order_delivered_customer_date > order_estimated_delivery_date;               -- 7,826 (not retained)

-- ---------- raw_reviews ----------
SELECT COUNT(*), COUNT(DISTINCT order_id), COUNT(DISTINCT review_id)
FROM raw_reviews;                                                      -- 99,224 | 98,673 | 98,410

SELECT review_score, COUNT(*) FROM raw_reviews GROUP BY review_score; -- only 1 to 5

SELECT COUNT(*) FROM (
    SELECT order_id FROM raw_reviews
    GROUP BY order_id
    HAVING COUNT(*) > 1 AND COUNT(DISTINCT review_score) > 1);        -- 202 orders with different scores

SELECT COUNT(*) FROM (
    SELECT order_id FROM raw_reviews
    GROUP BY order_id, review_answer_timestamp
    HAVING COUNT(*) > 1);                                              -- 0 (no ties on the answer timestamp)

SELECT COUNT(*) FROM raw_orders a
LEFT JOIN raw_reviews b USING (order_id)
WHERE b.order_id IS NULL;                                              -- 768 orders without a review

SELECT COUNT(*), COUNT(DISTINCT order_id) FROM reviews_clean;         -- 98,673 = 98,673

-- ---------- raw_geolocation ----------
SELECT COUNT(*), COUNT(DISTINCT geolocation_zip_code_prefix)
FROM raw_geolocation;                                                  -- 1,000,163 | 19,015

SELECT COUNT(*) FROM raw_customers a
JOIN raw_geolocation b
  ON a.customer_zip_code_prefix = b.geolocation_zip_code_prefix;      -- 15,083,455 (should be 99,441)

SELECT MIN(geolocation_lat), MAX(geolocation_lat),
       MIN(geolocation_lng), MAX(geolocation_lng) FROM raw_geolocation;   -- values outside Brazil

-- Postal codes that have no point inside Brazil
SELECT DISTINCT geolocation_zip_code_prefix FROM raw_geolocation
WHERE geolocation_zip_code_prefix NOT IN (
    SELECT DISTINCT geolocation_zip_code_prefix FROM raw_geolocation
    WHERE geolocation_lat BETWEEN -34 AND 6
      AND geolocation_lng BETWEEN -74 AND -28);                        -- 18243, 78131, 83252, 95130

SELECT COUNT(*) FROM raw_customers
WHERE customer_zip_code_prefix IN (18243, 78131, 83252, 95130);       -- 1
SELECT COUNT(*) FROM raw_sellers
WHERE seller_zip_code_prefix IN (18243, 78131, 83252, 95130);         -- 0

-- Customers and sellers whose postal code is absent from the table
SELECT COUNT(*) FROM raw_customers a
LEFT JOIN raw_geolocation b ON a.customer_zip_code_prefix = b.geolocation_zip_code_prefix
WHERE b.geolocation_zip_code_prefix IS NULL;                           -- 278
SELECT COUNT(*) FROM raw_sellers a
LEFT JOIN raw_geolocation b ON a.seller_zip_code_prefix = b.geolocation_zip_code_prefix
WHERE b.geolocation_zip_code_prefix IS NULL;                           -- 7

SELECT COUNT(*), COUNT(DISTINCT zip) FROM geo_clean;                  -- 19,011 = 19,011

-- ---------- raw_products ----------
SELECT COUNT(*), COUNT(DISTINCT product_id) FROM raw_products;        -- 32,951 = 32,951
SELECT COUNT(*), COUNT(DISTINCT product_category_name)
FROM raw_category_translation;                                         -- 71 = 71 (one row per category)

-- Categories without an English translation (besides the NULL category)
SELECT DISTINCT a.product_category_name
FROM raw_products a
LEFT JOIN raw_category_translation b ON a.product_category_name = b.product_category_name
WHERE b.product_category_name_english IS NULL;                         -- NULL, pc_gamer, portateis_cozinha

SELECT MIN(product_weight_g), MAX(product_weight_g) FROM raw_products;
SELECT COUNT(*) FROM raw_products WHERE product_weight_g IS NULL;     -- record the result
SELECT COUNT(*) FROM raw_products WHERE product_weight_g = 0;         -- zero weights exist (replaced by NULL)
SELECT COUNT(*) FROM raw_products WHERE product_length_cm IS NULL;    -- 2 (same for height and width)

SELECT COUNT(*) FROM products_clean;                                   -- 32,951
SELECT COUNT(*) FROM products_clean WHERE category = 'unknown';       -- 610

-- ---------- raw_order_items ----------
SELECT COUNT(*), COUNT(DISTINCT order_id) FROM raw_order_items;       -- 112,650 | 98,666

SELECT COUNT(*) FROM (
    SELECT order_id FROM raw_order_items
    GROUP BY order_id HAVING COUNT(DISTINCT seller_id) > 1);          -- 1,278 orders with several sellers

SELECT MIN(price), MAX(price) FROM raw_order_items;                    -- 0.85 | 6,735
SELECT COUNT(*) FROM raw_order_items WHERE freight_value = 0;         -- 383 (kept: plausible)

-- Orders without any item, by status
SELECT a.order_status, COUNT(*) FROM raw_orders a
LEFT JOIN raw_order_items b USING (order_id)
WHERE b.order_id IS NULL
GROUP BY a.order_status;                                               -- 775 orders, none 'delivered'

-- first_item and totals
SELECT COUNT(*), COUNT(DISTINCT order_id) FROM first_item;            -- 98,666 = 98,666
SELECT COUNT(*) FROM totals;                                           -- 98,666
SELECT ROUND(SUM(price), 2), ROUND(SUM(freight_value), 2) FROM raw_order_items;   -- must equal the next line
SELECT ROUND(SUM(price), 2), ROUND(SUM(freight_value), 2) FROM totals;
SELECT SUM(n_items) FROM totals;                                       -- 112,650

-- The seller kept is the one of item number 1 (expected: 0 differences)
SELECT COUNT(*) FROM first_item f
JOIN raw_order_items i ON i.order_id = f.order_id AND i.order_item_id = 1
WHERE f.seller_id <> i.seller_id;

-- ---------- raw_customers and raw_sellers ----------
SELECT COUNT(*), COUNT(DISTINCT customer_id), COUNT(DISTINCT customer_unique_id)
FROM raw_customers;                       -- 99,441 | 99,441 | (record the number of distinct real customers)
SELECT COUNT(*), COUNT(DISTINCT seller_id) FROM raw_sellers;          -- 3,095 = 3,095

-- ---------- fact_orders ----------
SELECT COUNT(*), SUM(is_late), ROUND(AVG(is_late) * 100, 2) FROM fact_orders;   -- 96,470 | 6,534 | 6.77
SELECT MIN(delivery_days), MAX(delivery_days),
       MIN(delay_days), MAX(delay_days) FROM fact_orders;             -- 0.53 | 209.63 | -147 | 188
SELECT COUNT(*) FROM fact_orders WHERE customer_lat IS NULL;          -- 265
SELECT COUNT(*) FROM fact_orders WHERE seller_lat IS NULL;            -- 215
SELECT COUNT(*) FROM fact_orders WHERE distance_km IS NOT NULL;       -- 95,991
SELECT COUNT(*) FROM fact_orders WHERE distance_km IS NULL;           -- 479
SELECT MIN(distance_km), MAX(distance_km) FROM fact_orders;           -- 0 | about 3,339
