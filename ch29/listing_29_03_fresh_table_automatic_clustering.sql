-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.3 - Fresh table with automatic clustering.
--
  

-- Fresh table with automatic clustering.
CREATE TABLE main.retail.orders_auto (
    order_id      BIGINT NOT NULL,
    customer_id   BIGINT NOT NULL,
    order_date    DATE,
    priority      STRING,
    total_amount  DECIMAL(18,2)
)
CLUSTER BY AUTO
TBLPROPERTIES (
    'delta.columnMapping.mode'    = 'name',
    'delta.enableDeletionVectors' = 'true'
);

-- Converting an explicitly-clustered table to AUTO.
-- Databricks will initially keep the existing keys, then adapt as it learns the workload.
-- (Use bare `CLUSTER BY AUTO`; the `SET CLUSTER BY AUTO` form is rejected by the parser.)
ALTER TABLE main.retail.orders CLUSTER BY AUTO;

-- Inspect the keys the platform has chosen at any moment.
DESCRIBE DETAIL main.retail.orders_auto;
-- The `clusteringColumns` column shows the current auto-selected keys.
