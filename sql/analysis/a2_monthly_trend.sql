-- Monthly orders, GMV and late-delivery rate. Full months only (Jan 2017 – Aug 2018).
SELECT purchase_month,
       COUNT(*)                                                   AS orders,
       ROUND(SUM(gmv), 0)                                         AS gmv_brl,
       ROUND(100 * AVG(is_late::INT) FILTER (WHERE is_delivered), 1) AS late_pct
FROM fct_orders
WHERE order_status NOT IN ('canceled', 'unavailable') AND gmv IS NOT NULL
  AND purchase_month BETWEEN DATE '2017-01-01' AND DATE '2018-08-01'
GROUP BY purchase_month
ORDER BY purchase_month;
