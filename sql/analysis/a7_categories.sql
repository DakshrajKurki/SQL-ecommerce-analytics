-- Top 10 categories by item revenue, with their delivery and review health.
SELECT category,
       COUNT(DISTINCT order_id)                       AS orders,
       ROUND(SUM(price), 0)                           AS item_revenue_brl,
       ROUND(100 * SUM(price) / SUM(SUM(price)) OVER (), 1) AS revenue_share_pct,
       ROUND(AVG(review_score), 2)                    AS avg_review,
       ROUND(100 * AVG(is_late::INT), 1)              AS late_pct
FROM fct_order_items
WHERE is_delivered
GROUP BY category
ORDER BY item_revenue_brl DESC
LIMIT 10;
