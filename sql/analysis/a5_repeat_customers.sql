-- How many customers ever come back, and what they are worth.
SELECT COUNT(*)                                              AS customers,
       SUM((orders >= 2)::INT)                               AS repeat_customers,
       ROUND(100 * AVG((orders >= 2)::INT), 2)               AS repeat_rate_pct,
       ROUND(AVG(lifetime_gmv) FILTER (WHERE orders = 1), 2) AS avg_gmv_one_time,
       ROUND(AVG(lifetime_gmv) FILTER (WHERE orders >= 2), 2) AS avg_gmv_repeat,
       ROUND(100 * SUM(lifetime_gmv) FILTER (WHERE orders >= 2) / SUM(lifetime_gmv), 1) AS repeat_share_of_gmv_pct
FROM dim_customers;
