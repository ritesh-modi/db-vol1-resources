-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 30, Listing 30.9 - Managed migration: rewrites the data into UC-managed storage.
--
  

-- Managed migration: rewrites the data into UC-managed storage.
-- UC's CTAS does not accept inline column-type definitions; types are
-- inferred from the SELECT projection. The casts in SELECT give the
-- columns the storage types we want. NOT NULL is added afterwards via
-- ALTER TABLE.
CREATE TABLE main.retail.orders
CLUSTER BY (customer_id, order_date)                     -- Chapter 29
TBLPROPERTIES (
    'delta.columnMapping.mode'        = 'name',
    'delta.enableDeletionVectors'     = 'true',
    'delta.predictiveOptimization'    = 'true'           -- opt in to PO explicitly
)
AS
SELECT
    CAST(order_id       AS BIGINT)        AS order_id,
    CAST(customer_id    AS BIGINT)        AS customer_id,
    CAST(order_date     AS DATE)          AS order_date,
    priority,
    CAST(total_amount   AS DECIMAL(18,2)) AS total_amount
FROM   hive_metastore.retail.orders;

ALTER TABLE main.retail.orders ALTER COLUMN order_id    SET NOT NULL;
ALTER TABLE main.retail.orders ALTER COLUMN customer_id SET NOT NULL;

-- Verify row count matches.
SELECT COUNT(*) AS old FROM hive_metastore.retail.orders;
SELECT COUNT(*) AS new FROM main.retail.orders;

-- Repoint any downstream pipelines to the UC name before dropping HMS.
-- (Use system.access.table_lineage to find every current consumer.)
