-- Staging: one typed view per raw Olist CSV. ${DATA} is replaced by run.py with the data folder.
CREATE OR REPLACE VIEW stg_orders AS
SELECT order_id, customer_id, order_status,
       order_purchase_timestamp       AS purchased_at,
       order_approved_at              AS approved_at,
       order_delivered_carrier_date   AS shipped_at,
       order_delivered_customer_date  AS delivered_at,
       order_estimated_delivery_date  AS estimated_delivery_at
FROM read_csv_auto('${DATA}/olist_orders_dataset.csv');

CREATE OR REPLACE VIEW stg_customers AS
SELECT customer_id, customer_unique_id, customer_zip_code_prefix AS zip_prefix,
       customer_city AS city, customer_state AS state
FROM read_csv_auto('${DATA}/olist_customers_dataset.csv');

CREATE OR REPLACE VIEW stg_order_items AS
SELECT order_id, order_item_id, product_id, seller_id, price, freight_value
FROM read_csv_auto('${DATA}/olist_order_items_dataset.csv');

CREATE OR REPLACE VIEW stg_payments AS
SELECT order_id, payment_sequential, payment_type, payment_installments, payment_value
FROM read_csv_auto('${DATA}/olist_order_payments_dataset.csv');

CREATE OR REPLACE VIEW stg_reviews AS
SELECT review_id, order_id, review_score, review_creation_date, review_answer_timestamp
FROM read_csv_auto('${DATA}/olist_order_reviews_dataset.csv');

CREATE OR REPLACE VIEW stg_products AS
SELECT p.product_id,
       COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
       p.product_weight_g AS weight_g
FROM read_csv_auto('${DATA}/olist_products_dataset.csv') p
LEFT JOIN read_csv_auto('${DATA}/product_category_name_translation.csv') t
       USING (product_category_name);

CREATE OR REPLACE VIEW stg_sellers AS
SELECT seller_id, seller_state
FROM read_csv_auto('${DATA}/olist_sellers_dataset.csv');
