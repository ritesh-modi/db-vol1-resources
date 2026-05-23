-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.3 - Create a new table with UniForm enabled.
--
  

-- Create a new table with UniForm enabled.
CREATE TABLE main.retail.orders_uniform (
    order_id      BIGINT NOT NULL,
    customer_id   BIGINT NOT NULL,
    order_date    DATE,
    priority      STRING,
    total_amount  DECIMAL(18,2)
)
TBLPROPERTIES (
    'delta.enableIcebergCompatV2' = 'true',              -- UniForm on
    'delta.universalFormat.enabledFormats' = 'iceberg',  -- emit Iceberg metadata
    'delta.columnMapping.mode'    = 'name',
    'delta.enableDeletionVectors' = 'false'
);

-- Convert an existing Delta table to UniForm (one command, background backfill).
ALTER TABLE main.retail.orders SET TBLPROPERTIES (
    'delta.enableIcebergCompatV2' = 'true',
    'delta.universalFormat.enabledFormats' = 'iceberg'
);

-- From Databricks, the table behaves exactly like a Delta table.
INSERT INTO main.retail.orders_uniform SELECT * FROM main.retail.orders_snapshot;

-- External Iceberg engines see the same table through the REST Catalog (Section 28.4).
