-- ============================================================
-- 07_seller_scorecard.sql
-- Purpose : one row per seller with enough orders to be judged
-- Rules   : sellers with at least 30 delivered orders (621 sellers,
--           83.3% of orders); to_watch = 1 when the late rate exceeds
--           twice the national rate (2 x 6.77% = 13.54%).
--           The threshold is a judgement call.
-- Units   : late_rate_pct is a percentage from 0 to 100 (13.54, not 0.1354)
-- Input   : fact_orders
-- Output  : seller_scorecard (621 rows)
-- Checks  : 54 sellers flagged; they handle 4,294 orders and have 737 late
--           orders (11.28% of the 6,534 late orders)
-- ============================================================
DROP TABLE IF EXISTS seller_scorecard;

CREATE TABLE seller_scorecard AS
SELECT seller_id,
       seller_state,
       COUNT(*)                                   AS n_orders,
       ROUND(SUM(is_late) * 100.0 / COUNT(*), 2)  AS late_rate_pct,
       SUM(is_late)                               AS late_orders,
       ROUND(AVG(review_score), 2)                AS avg_review,
       CASE WHEN ROUND(SUM(is_late) * 100.0 / COUNT(*), 2) > 2 * 6.77
            THEN 1 ELSE 0 END                     AS to_watch
FROM fact_orders
GROUP BY seller_id, seller_state
HAVING COUNT(*) >= 30
ORDER BY late_rate_pct DESC;
