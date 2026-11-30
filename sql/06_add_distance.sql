-- ============================================================
-- 06_add_distance.sql
-- Purpose : add the seller-to-customer distance (km) to fact_orders
-- Method  : haversine formula on the postal-code coordinates
-- Requires: a SQLite build with math functions (sin, cos, asin, radians,
--           power); test with:  SELECT sin(1), radians(180), asin(0.5);
-- Run     : once, right after 05_fact_orders.sql (05 recreates the table)
-- Checks  : 95,991 orders with a distance, 479 without
--           (265 customers and 215 sellers without coordinates)
--           minimum 0 (same postal code), maximum about 3,339 km
-- ============================================================
ALTER TABLE fact_orders ADD COLUMN distance_km REAL;

UPDATE fact_orders
SET distance_km = 6371 * 2 * asin(sqrt(
        power(sin(radians(customer_lat - seller_lat) / 2), 2) +
        cos(radians(seller_lat)) * cos(radians(customer_lat)) *
        power(sin(radians(customer_lng - seller_lng) / 2), 2)));
