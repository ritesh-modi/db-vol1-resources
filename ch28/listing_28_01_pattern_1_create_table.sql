-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.1 - Pattern 1: CREATE TABLE with an explicit schema.
--
  

-- Pattern 1: CREATE TABLE with an explicit schema.
CREATE TABLE main.retail.orders (
    order_id      BIGINT NOT NULL,
    customer_id   BIGINT NOT NULL,
    order_date    DATE,
    priority      STRING,
    total_amount  DECIMAL(18,2)
)
COMMENT 'Retail orders fact table, nightly ingestion via Auto Loader.'
TBLPROPERTIES (
    'delta.columnMapping.mode'    = 'name',              -- safe column renames (Ch 28.5)
    'delta.enableDeletionVectors' = 'true'               -- MERGE performance (Ch 28.5)
);

-- Pattern 2: CTAS from an existing source in the samples catalog.
CREATE OR REPLACE TABLE main.retail.orders_snapshot
  AS
  SELECT
    o_orderkey   AS order_id,
    o_custkey    AS customer_id,
    o_orderdate  AS order_date,
    o_orderpriority AS priority,
    o_totalprice AS total_amount
  FROM samples.tpch.orders
  WHERE o_orderdate >= DATE'2025-01-01';

-- Pattern 3: CTL to copy schema but not data, useful for staging tables.
CREATE TABLE main.retail.orders_staging
  LIKE main.retail.orders;
