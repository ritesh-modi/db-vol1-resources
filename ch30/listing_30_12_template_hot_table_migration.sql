-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.12 - Template for one hot-table migration.
--
  

-- Template for one hot-table migration.
-- Inline column-type lists are not accepted by UC CTAS; the explicit casts
-- in the SELECT projection give each column the storage type we want.
CREATE TABLE main.retail.orders
CLUSTER BY (customer_id, order_date)
TBLPROPERTIES (
    'delta.columnMapping.mode'        = 'name',
    'delta.enableDeletionVectors'     = 'true',
    'delta.predictiveOptimization'    = 'true'
)
AS
SELECT
    CAST(order_id      AS BIGINT)        AS order_id,
    CAST(customer_id   AS BIGINT)        AS customer_id,
    CAST(order_date    AS DATE)          AS order_date,
    priority,
    CAST(total_amount  AS DECIMAL(18,2)) AS total_amount
FROM hive_metastore.retail.orders;

-- Verify row count and sample matches.
SELECT (SELECT COUNT(*) FROM main.retail.orders)
       - (SELECT COUNT(*) FROM hive_metastore.retail.orders) AS row_count_delta;
