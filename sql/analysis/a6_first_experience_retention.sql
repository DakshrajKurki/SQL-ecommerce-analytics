-- Does a customer's first order experience predict whether they return?
WITH first_orders AS (
    SELECT customer_unique_id, is_late, review_score
    FROM fct_orders
    WHERE is_delivered
    QUALIFY ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY purchased_at, order_id) = 1
)
SELECT CASE WHEN f.review_score >= 4 THEN 'First review 4–5 stars'
            WHEN f.review_score <= 2 THEN 'First review 1–2 stars'
            ELSE 'First review 3 stars' END             AS first_experience,
       COUNT(*)                                          AS customers,
       ROUND(100 * AVG((d.orders >= 2)::INT), 2)         AS came_back_pct
FROM first_orders f
JOIN dim_customers d USING (customer_unique_id)
WHERE f.review_score IS NOT NULL
GROUP BY 1
ORDER BY 1;
