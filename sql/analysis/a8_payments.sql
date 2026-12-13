-- Payment mix and instalment use (non-canceled orders).
SELECT main_payment_type,
       COUNT(*)                                         AS orders,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS order_share_pct,
       ROUND(AVG(paid_value), 2)                        AS avg_paid_brl,
       ROUND(AVG(installments), 1)                      AS avg_installments,
       ROUND(100 * AVG((installments >= 6)::INT), 1)    AS pct_6plus_installments
FROM fct_orders
WHERE order_status NOT IN ('canceled', 'unavailable') AND main_payment_type IS NOT NULL
GROUP BY 1
ORDER BY orders DESC;
