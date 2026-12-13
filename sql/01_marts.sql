-- Marts: a small star schema. Grain of fct_orders = one row per order.

-- An order can have several reviews; keep the most recent answer.
CREATE OR REPLACE TABLE int_order_review AS
SELECT order_id, review_score
FROM stg_reviews
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id
                           ORDER BY review_answer_timestamp DESC, review_id) = 1;

CREATE OR REPLACE TABLE int_order_value AS
SELECT order_id,
       COUNT(*)                       AS items,
       COUNT(DISTINCT seller_id)      AS sellers,
       SUM(price)                     AS item_value,
       SUM(freight_value)             AS freight_value
FROM stg_order_items
GROUP BY order_id;

CREATE OR REPLACE TABLE int_order_payment AS
SELECT order_id,
       SUM(payment_value)                         AS paid_value,
       ARG_MAX(payment_type, payment_value)       AS main_payment_type,
       MAX(payment_installments)                  AS installments
FROM stg_payments
GROUP BY order_id;

CREATE OR REPLACE TABLE fct_orders AS
SELECT o.order_id,
       c.customer_unique_id,
       c.state                                        AS customer_state,
       o.order_status,
       o.purchased_at,
       DATE_TRUNC('month', o.purchased_at)::DATE      AS purchase_month,
       o.delivered_at,
       o.estimated_delivery_at,
       v.items, v.sellers, v.item_value, v.freight_value,
       v.item_value + v.freight_value                 AS gmv,
       p.paid_value, p.main_payment_type, p.installments,
       r.review_score,
       o.order_status = 'delivered' AND o.delivered_at IS NOT NULL AS is_delivered,
       DATE_DIFF('hour', o.purchased_at, o.delivered_at) / 24.0      AS delivery_days,
       CASE WHEN o.delivered_at IS NULL THEN NULL
            ELSE o.delivered_at::DATE > o.estimated_delivery_at::DATE END AS is_late,
       CASE WHEN o.delivered_at IS NULL THEN NULL
            ELSE DATE_DIFF('day', o.estimated_delivery_at::DATE, o.delivered_at::DATE) END AS days_vs_estimate
FROM stg_orders o
JOIN stg_customers c USING (customer_id)
LEFT JOIN int_order_value   v USING (order_id)
LEFT JOIN int_order_payment p USING (order_id)
LEFT JOIN int_order_review  r USING (order_id);

CREATE OR REPLACE TABLE fct_order_items AS
SELECT i.order_id, i.order_item_id, i.product_id, pr.category, i.seller_id, s.seller_state,
       i.price, i.freight_value, f.customer_state, f.purchase_month, f.is_delivered, f.is_late, f.review_score
FROM stg_order_items i
JOIN fct_orders f USING (order_id)
LEFT JOIN stg_products pr USING (product_id)
LEFT JOIN stg_sellers  s  USING (seller_id);

CREATE OR REPLACE TABLE dim_customers AS
SELECT customer_unique_id,
       ANY_VALUE(customer_state)            AS state,
       COUNT(*)                             AS orders,
       SUM(gmv)                             AS lifetime_gmv,
       MIN(purchased_at)                    AS first_order_at,
       MAX(purchased_at)                    AS last_order_at
FROM fct_orders
WHERE is_delivered
GROUP BY customer_unique_id;
