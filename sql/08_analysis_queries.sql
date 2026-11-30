-- ============================================================
-- 08_analysis_queries.sql
-- The analyses behind the README, run on fact_orders and seller_scorecard.
-- Each block states the question and the result obtained.
-- ============================================================

-- 1. Overall level of delay
--    Result: 96,470 orders | 6.77% late | 12.6 days delivered vs 23.7 promised | rating 4.16
SELECT COUNT(order_id)                                          AS orders,
       ROUND(SUM(is_late) * 100.0 / COUNT(order_id), 2)         AS late_rate_pct,
       ROUND(AVG(delivery_days), 1)                             AS avg_delivery_days,
       ROUND(AVG(estimated_days), 1)                            AS avg_promised_days,
       ROUND(AVG(review_score), 2)                              AS avg_rating
FROM fact_orders;

-- 2. Late rate by customer state (states with at least 200 orders)
--    Result: AL 21.41% | MA 17.43% | SE 15.22% | ... | SP 4.49% | RO 2.88%
--    RR, AC, AP and AM (333 orders) fall under the threshold
SELECT customer_state,
       COUNT(order_id)                                          AS orders,
       ROUND(SUM(is_late) * 100.0 / COUNT(order_id), 2)         AS late_rate_pct,
       ROUND(AVG(delivery_days), 1)                             AS avg_delivery_days,
       ROUND(AVG(estimated_days), 1)                            AS avg_promised_days
FROM fact_orders
GROUP BY customer_state
HAVING COUNT(*) >= 200
ORDER BY late_rate_pct DESC;

-- 3. Impact of delay on customer reviews (orders with a review only)
--    Result: average rating 4.29 / 3.29 / 2.10 / 1.70 ;
--            share of 1-2 star reviews 9.27% / 32.13% / 67.68% / 79.29%
SELECT CASE WHEN delay_days <= 0 THEN '1. On time or early'
            WHEN delay_days BETWEEN 1 AND 3 THEN '2. 1-3 days late'
            WHEN delay_days BETWEEN 4 AND 7 THEN '3. 4-7 days late'
            WHEN delay_days > 7 THEN '4. More than 7 days late' END AS delay_bucket,
       COUNT(order_id)                                          AS orders,
       ROUND(AVG(review_score), 2)                              AS avg_rating,
       ROUND(COUNT(CASE WHEN review_score IN (1, 2) THEN review_score END) * 100.0
             / COUNT(order_id), 2)                              AS share_1_2_stars_pct
FROM fact_orders
WHERE review_score IS NOT NULL
GROUP BY delay_bucket
ORDER BY delay_bucket;

-- 4. Seller scorecard: coverage and flagged sellers
SELECT COUNT(*) AS sellers_scored FROM seller_scorecard;                              -- 621
SELECT SUM(n_orders) * 100.0 / 96470 AS share_of_orders FROM seller_scorecard;        -- 83.3
SELECT SUM(to_watch) AS flagged_sellers FROM seller_scorecard;                        -- 54

-- Share of late orders explained by the flagged sellers
--    Result: 4,294 orders, 737 late orders = 11.28% of the 6,534 late orders
SELECT SUM(n_orders)    AS orders_of_flagged_sellers,
       SUM(late_orders) AS late_orders_of_flagged_sellers,
       SUM(late_orders) * 100.0 / 6534 AS share_of_all_late_orders_pct
FROM seller_scorecard
WHERE to_watch = 1;

-- Average of the seller ratings, flagged versus not flagged
--    Result: 3.80 versus 4.21 (unweighted mean of seller-level ratings)
SELECT CASE WHEN to_watch = 1 THEN 'flagged' ELSE 'not_flagged' END AS seller_group,
       ROUND(AVG(avg_review), 2) AS avg_of_seller_ratings
FROM seller_scorecard
GROUP BY to_watch;

-- State of the flagged sellers
--    Result: SP 40, PR 5, RJ 3, MG 3, SC 2, MA 1
SELECT seller_state, COUNT(*) AS flagged_sellers
FROM seller_scorecard
WHERE to_watch = 1
GROUP BY seller_state
ORDER BY flagged_sellers DESC;

-- 5. Late rate and delivery time by distance (orders with a distance)
--    Result: 17,904 / 36,995 / 25,745 / 9,739 / 5,608 orders ;
--            delivery time 6.5 / 11.5 / 14.3 / 18.0 / 21.2 days
--            late rate rises from about 4.4% to about 12.0%
SELECT CASE WHEN distance_km < 100  THEN '1. Under 100 km'
            WHEN distance_km < 500  THEN '2. 100-500 km'
            WHEN distance_km < 1000 THEN '3. 500-1,000 km'
            WHEN distance_km < 2000 THEN '4. 1,000-2,000 km'
            ELSE '5. Over 2,000 km' END                         AS distance_bucket,
       COUNT(*)                                                 AS orders,
       SUM(is_late)                                             AS late_orders,
       ROUND(SUM(is_late) * 100.0 / COUNT(*), 2)                AS late_rate_pct,
       ROUND(AVG(delivery_days), 2)                             AS avg_delivery_days
FROM fact_orders
WHERE distance_km IS NOT NULL
GROUP BY distance_bucket
ORDER BY distance_bucket;

-- 6. Same analysis for customers in Rio de Janeiro (RJ)
--    Result: late rate 5.29% / 11.97% / 14.16% / 9.38% / 5.45% on
--            813 / 6,711 / 4,124 / 597 / 55 orders. Buckets above 1,000 km
--            are too small to interpret. At comparable distances (100-1,000 km)
--            RJ's late rate is about twice the national rate.
SELECT CASE WHEN distance_km < 100  THEN '1. Under 100 km'
            WHEN distance_km < 500  THEN '2. 100-500 km'
            WHEN distance_km < 1000 THEN '3. 500-1,000 km'
            WHEN distance_km < 2000 THEN '4. 1,000-2,000 km'
            ELSE '5. Over 2,000 km' END                         AS distance_bucket,
       COUNT(*)                                                 AS orders,
       SUM(is_late)                                             AS late_orders,
       ROUND(SUM(is_late) * 100.0 / COUNT(*), 2)                AS late_rate_pct,
       ROUND(AVG(delivery_days), 2)                             AS avg_delivery_days
FROM fact_orders
WHERE distance_km IS NOT NULL
  AND customer_state = 'RJ'
GROUP BY distance_bucket
ORDER BY distance_bucket;
