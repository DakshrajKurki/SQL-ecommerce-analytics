-- How delivery against the promised date moves the review score (delivered, reviewed orders).
SELECT CASE WHEN days_vs_estimate <= -7 THEN '1. 7+ days early'
            WHEN days_vs_estimate <=  0 THEN '2. On time (0–6 days early)'
            WHEN days_vs_estimate <=  3 THEN '3. 1–3 days late'
            WHEN days_vs_estimate <=  7 THEN '4. 4–7 days late'
            ELSE                             '5. 8+ days late' END       AS delivery_bucket,
       COUNT(*)                                                        AS orders,
       ROUND(AVG(review_score), 2)                                     AS avg_review,
       ROUND(100 * AVG((review_score <= 2)::INT), 1)                   AS pct_1_or_2_stars
FROM fct_orders
WHERE is_delivered AND review_score IS NOT NULL
GROUP BY 1
ORDER BY 1;
