-- ============================================================
-- 03_clean_products.sql
-- Purpose : English product category, weight and volume per product
-- Decisions:
--   * LEFT JOIN so that no product is lost when a translation is missing
--   * 610 products without category -> 'unknown'; two untranslated
--     categories (pc_gamer, portateis_cozinha) keep their original name
--   * a zero weight is not a real measurement -> NULL
--   * volume = length x height x width (NULL if a dimension is missing)
-- Input   : raw_products, raw_category_translation
-- Output  : products_clean (32,951 rows, same as raw_products)
-- Checks  : COUNT(*) = 32,951 ; category = 'unknown' for 610 products
-- ============================================================
DROP TABLE IF EXISTS products_clean;

CREATE TABLE products_clean AS
SELECT p.product_id,
       COALESCE(t.product_category_name_english,
                p.product_category_name,
                'unknown')                                AS category,
       NULLIF(p.product_weight_g, 0)                      AS weight_g,
       p.product_length_cm * p.product_height_cm * p.product_width_cm AS volume_cm3
FROM raw_products p
LEFT JOIN raw_category_translation t
       ON p.product_category_name = t.product_category_name;
