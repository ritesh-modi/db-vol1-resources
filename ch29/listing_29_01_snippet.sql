-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.1 - extracted listing
--
  

CREATE TABLE main.retail.orders (
    order_id      BIGINT NOT NULL,
    customer_id   BIGINT NOT NULL,
    order_date    DATE,
    priority      STRING,
    total_amount  DECIMAL(18,2)
)
CLUSTER BY (customer_id, order_date)
COMMENT 'Retail orders fact table, Liquid-clustered for point lookups + date ranges.'
TBLPROPERTIES (
    'delta.columnMapping.mode'    = 'name',
    'delta.enableDeletionVectors' = 'true'
);

-- After a few INSERT runs, OPTIMIZE runs incremental re-clustering.
INSERT INTO main.retail.orders SELECT * FROM samples.tpch.orders_normalized;
OPTIMIZE main.retail.orders;
