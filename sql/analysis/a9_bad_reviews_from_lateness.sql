-- How many 1–2 star reviews would disappear if late orders were reviewed like on-time ones?
-- Baseline = 1–2 star rate of orders delivered on or before the promised date.
WITH reviewed AS (
    SELECT is_late, (review_score <= 2)::INT AS bad
    FROM fct_orders
    WHERE is_delivered AND review_score IS NOT NULL
),
base AS (SELECT AVG(bad) AS rate FROM reviewed WHERE NOT is_late)
SELECT (SELECT COUNT(*) FROM reviewed WHERE is_late)                         AS late_orders,
       ROUND(100.0 * (SELECT COUNT(*) FROM reviewed WHERE is_late) / (SELECT COUNT(*) FROM reviewed), 1) AS late_share_of_orders_pct,
       (SELECT SUM(bad) FROM reviewed)                                       AS all_bad_reviews,
       ROUND((SELECT SUM(bad) - COUNT(*) * (SELECT rate FROM base) FROM reviewed WHERE is_late)) AS excess_bad_reviews_from_late,
       ROUND(100 * (SELECT SUM(bad) - COUNT(*) * (SELECT rate FROM base) FROM reviewed WHERE is_late)
                 / (SELECT SUM(bad) FROM reviewed), 1)                       AS share_of_bad_reviews_pct;
