-- ============================================================
-- 02_clean_geolocation.sql
-- Purpose : one coordinate pair per postal code
-- Why     : 1,000,163 rows for 19,015 postal codes. A direct join with
--           customers returns 15,083,455 rows instead of 99,441.
--           Points outside Brazil's bounding box are excluded first
--           (latitude -34 to 6, longitude -74 to -28; 57 rows at most),
--           which removes 4 postal codes (1 customer, no seller).
-- Input   : raw_geolocation
-- Output  : geo_clean (19,011 rows, one per postal code)
-- Checks  : COUNT(*) = COUNT(DISTINCT zip) = 19,011
-- Note    : coordinates are the average of the points of each postal code
--           (centre of the postal code, not an exact address)
-- ============================================================
DROP TABLE IF EXISTS geo_clean;

CREATE TABLE geo_clean AS
SELECT geolocation_zip_code_prefix AS zip,
       AVG(geolocation_lat)        AS lat,
       AVG(geolocation_lng)        AS lng
FROM raw_geolocation
WHERE geolocation_lat BETWEEN -34 AND 6
  AND geolocation_lng BETWEEN -74 AND -28
GROUP BY geolocation_zip_code_prefix;
