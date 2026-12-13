-- Delivery performance by customer state (states with 500+ delivered orders).
SELECT customer_state,
       COUNT(*)                                       AS delivered_orders,
       ROUND(MEDIAN(delivery_days), 1)                AS median_delivery_days,
       ROUND(100 * AVG(is_late::INT), 1)              AS late_pct,
       ROUND(AVG(review_score), 2)                    AS avg_review,
       ROUND(AVG(freight_value / NULLIF(gmv, 0)) * 100, 1) AS freight_share_pct
FROM fct_orders
WHERE is_delivered
GROUP BY customer_state
HAVING COUNT(*) >= 500
ORDER BY late_pct DESC;
