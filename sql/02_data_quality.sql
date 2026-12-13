-- Each row is one check: failing_rows must be 0 unless the check is marked informational.
SELECT 'orders: order_id is unique' AS check_name, 0 AS informational,
       COUNT(*) - COUNT(DISTINCT order_id) AS failing_rows FROM stg_orders
UNION ALL
SELECT 'fct_orders: one row per order', 0, (SELECT COUNT(*) FROM fct_orders) - (SELECT COUNT(*) FROM stg_orders)
UNION ALL
SELECT 'order_items: every item has a known order', 0,
       COUNT(*) FROM stg_order_items i ANTI JOIN stg_orders o USING (order_id)
UNION ALL
SELECT 'order_items: price is positive', 0, COUNT(*) FROM stg_order_items WHERE price <= 0
UNION ALL
SELECT 'reviews: score between 1 and 5', 0, COUNT(*) FROM stg_reviews WHERE review_score NOT BETWEEN 1 AND 5
UNION ALL
SELECT 'delivered orders missing a delivery date', 1,
       COUNT(*) FROM stg_orders WHERE order_status = 'delivered' AND delivered_at IS NULL
UNION ALL
SELECT 'delivered before purchase', 1,
       COUNT(*) FROM stg_orders WHERE delivered_at < purchased_at
UNION ALL
SELECT 'orders with no items (mostly canceled/unavailable)', 1,
       COUNT(*) FROM fct_orders WHERE items IS NULL
UNION ALL
SELECT 'orders with more than one review (deduplicated in marts)', 1,
       COUNT(*) FROM (SELECT order_id FROM stg_reviews GROUP BY 1 HAVING COUNT(*) > 1)
UNION ALL
SELECT 'paid value differs from items + freight by > R$1', 1,
       COUNT(*) FROM fct_orders WHERE is_delivered AND ABS(paid_value - gmv) > 1;
