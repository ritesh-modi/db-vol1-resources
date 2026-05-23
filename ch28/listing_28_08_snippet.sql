-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.8 - extracted listing
--
  

CREATE TABLE main.retail_bronze.orders (
    order_id        BIGINT,
    customer_id     BIGINT,
    order_date      DATE,
    priority        STRING,
    total_amount    DECIMAL(18,2),
    order_status    STRING,
    load_timestamp  TIMESTAMP
)
TBLPROPERTIES (
    'delta.columnMapping.mode'    = 'name',
    'delta.enableDeletionVectors' = 'true'
);

INSERT INTO main.retail_bronze.orders
SELECT
    o_orderkey                     AS order_id,
    o_custkey                      AS customer_id,
    o_orderdate                    AS order_date,
    o_orderpriority                AS priority,
    o_totalprice                   AS total_amount,
    CASE WHEN o_orderstatus = 'F' THEN 'completed'
         WHEN o_orderstatus = 'O' THEN 'open'
         ELSE 'cancelled' END      AS order_status,
    current_timestamp()            AS load_timestamp
FROM samples.tpch.orders;
