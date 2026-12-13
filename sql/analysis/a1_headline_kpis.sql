-- Headline KPIs. Scope: orders not canceled or unavailable.
SELECT COUNT(*)                                            AS orders,
       COUNT(DISTINCT customer_unique_id)                  AS customers,
       ROUND(SUM(gmv), 0)                                  AS gmv_brl,
       ROUND(AVG(gmv), 2)                                  AS avg_order_value_brl,
       ROUND(AVG(review_score), 2)                         AS avg_review_score,
       ROUND(100 * AVG(is_late::INT) FILTER (WHERE is_delivered), 1)  AS late_delivery_pct,
       ROUND(MEDIAN(delivery_days) FILTER (WHERE is_delivered), 1)    AS median_delivery_days
FROM fct_orders
WHERE order_status NOT IN ('canceled', 'unavailable') AND gmv IS NOT NULL;
