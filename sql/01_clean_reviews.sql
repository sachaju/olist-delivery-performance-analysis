-- ============================================================
-- 01_clean_reviews.sql
-- Purpose : keep one review per order (the most recent one)
-- Why     : 99,224 review rows for 98,673 orders; 202 orders have
--           several reviews with different scores. A direct join
--           would duplicate orders.
-- Input   : raw_reviews
-- Output  : reviews_clean (98,673 rows, one per order)
-- Checks  : COUNT(*) = COUNT(DISTINCT order_id) = 98,673
-- ============================================================
DROP TABLE IF EXISTS reviews_clean;

CREATE TABLE reviews_clean AS
SELECT order_id, review_score, review_answer_timestamp
FROM (
    SELECT order_id,
           review_score,
           review_answer_timestamp,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY review_answer_timestamp DESC) AS rn
    FROM raw_reviews
)
WHERE rn = 1;
