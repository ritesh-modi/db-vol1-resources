-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.9 - extracted listing
--
  

CREATE TABLE main.retail_silver.orders_clean (
    order_id        BIGINT NOT NULL,
    customer_id     BIGINT NOT NULL,
    order_date      DATE,
    priority        STRING,
    total_amount    DECIMAL(18,2),
    order_status    STRING,
    order_month     DATE
)
TBLPROPERTIES (
    'delta.columnMapping.mode'    = 'name',
    'delta.enableDeletionVectors' = 'true'
);

MERGE INTO main.retail_silver.orders_clean tgt
USING (
    SELECT
        order_id, customer_id, order_date, priority, total_amount, order_status,
        date_trunc('month', order_date) AS order_month
    FROM main.retail_bronze.orders
    WHERE order_id IS NOT NULL
) src
ON tgt.order_id = src.order_id
WHEN MATCHED AND tgt.order_status != src.order_status THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *;
