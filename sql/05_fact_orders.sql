-- ============================================================
-- 05_fact_orders.sql
-- Purpose : the analysis table, one row per delivered order
-- Grain   : 96,470 rows (status 'delivered' with a delivery date;
--           8 delivered orders without a delivery date are excluded)
-- Definitions:
--   delivery_days  actual elapsed time from purchase to delivery (days)
--   estimated_days promised time from purchase to the estimated date (days)
--   delay_days     delivery date minus estimated date, at DAY level
--                  (positive = late)
--   is_late        1 when the delivery DAY is after the estimated DAY.
--                  The estimated date is always at midnight, so an order
--                  delivered during the promised day has kept its promise.
--                  (Comparing with time of day would give 7,826 late orders
--                  instead of 6,534.)
-- Inputs  : raw_orders, first_item, totals, raw_customers, raw_sellers,
--           products_clean, reviews_clean, geo_clean
-- Checks  : COUNT(*) = 96,470 ; SUM(is_late) = 6,534 (6.77%)
-- Note    : the row count was checked after every join; JOIN where a match
--           always exists, LEFT JOIN where it may not (products, reviews,
--           coordinates)
-- ============================================================
DROP TABLE IF EXISTS fact_orders;

CREATE TABLE fact_orders AS
SELECT o.order_id,
       o.order_purchase_timestamp,
       o.order_approved_at,
       o.order_delivered_carrier_date,
       o.order_delivered_customer_date,
       o.order_estimated_delivery_date,
       fi.seller_id,
       s.seller_state,
       s.seller_zip_code_prefix,
       c.customer_unique_id,
       c.customer_state,
       c.customer_zip_code_prefix,
       p.category,
       p.weight_g,
       p.volume_cm3,
       t.n_items,
       t.price,
       t.freight_value,
       r.review_score,
       gs.lat AS seller_lat,
       gs.lng AS seller_lng,
       gc.lat AS customer_lat,
       gc.lng AS customer_lng,
       julianday(o.order_delivered_customer_date) - julianday(o.order_purchase_timestamp) AS delivery_days,
       julianday(o.order_estimated_delivery_date) - julianday(o.order_purchase_timestamp) AS estimated_days,
       julianday(date(o.order_delivered_customer_date)) - julianday(date(o.order_estimated_delivery_date)) AS delay_days,
       CASE WHEN date(o.order_delivered_customer_date) > date(o.order_estimated_delivery_date)
            THEN 1 ELSE 0 END AS is_late
FROM raw_orders o
JOIN first_item fi       ON o.order_id = fi.order_id
JOIN totals t            ON o.order_id = t.order_id
JOIN raw_customers c     ON o.customer_id = c.customer_id
JOIN raw_sellers s       ON fi.seller_id = s.seller_id
LEFT JOIN products_clean p ON fi.product_id = p.product_id
LEFT JOIN reviews_clean r  ON o.order_id = r.order_id
LEFT JOIN geo_clean gs     ON s.seller_zip_code_prefix = gs.zip
LEFT JOIN geo_clean gc     ON c.customer_zip_code_prefix = gc.zip
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL;
