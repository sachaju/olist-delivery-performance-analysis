-- ============================================================
-- 04_first_item_and_totals.sql
-- Purpose : bring order items (112,650 rows) down to one row per order
-- Decisions:
--   * first_item : each order is attributed to the seller and product of
--     its first item (smallest order_item_id). Simplification: 1,278
--     orders involve several sellers (about 1.3%).
--   * totals     : item count, total price and total freight per order
-- Input   : raw_order_items
-- Output  : first_item, totals (98,666 rows each)
-- Checks  : COUNT(*) = COUNT(DISTINCT order_id) = 98,666 in both tables
--           SUM(price) and SUM(freight_value) equal the raw totals
--           775 orders have no item at all; none of them is delivered
-- ============================================================
DROP TABLE IF EXISTS first_item;
DROP TABLE IF EXISTS totals;

CREATE TABLE first_item AS
SELECT order_id, seller_id, product_id
FROM (
    SELECT order_id, seller_id, product_id,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY order_item_id) AS rn
    FROM raw_order_items
)
WHERE rn = 1;

CREATE TABLE totals AS
SELECT order_id,
       COUNT(*)            AS n_items,
       SUM(price)          AS price,
       SUM(freight_value)  AS freight_value
FROM raw_order_items
GROUP BY order_id;
