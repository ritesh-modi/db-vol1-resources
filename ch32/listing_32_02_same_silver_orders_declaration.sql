-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 32, Listing 32.2 - Same silver_orders declaration, SQL shape.
--
  

-- Same silver_orders declaration, SQL shape.
CREATE OR REFRESH MATERIALIZED VIEW silver_orders
  (CONSTRAINT valid_customer_id EXPECT (customer_id IS NOT NULL))
  COMMENT 'Cleaned orders, one row per order, non-null customer_id.'
  TBLPROPERTIES ('quality' = 'silver',
                 'delta.enableDeletionVectors' = 'true')
AS
SELECT
    order_id,
    customer_id,
    to_date(order_ts) AS order_date,
    total_amount,
    priority
FROM STREAM(LIVE.bronze_orders)
WHERE customer_id IS NOT NULL;
