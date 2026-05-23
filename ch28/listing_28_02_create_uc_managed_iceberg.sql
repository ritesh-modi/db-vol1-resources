-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.2 - Create a UC-managed Iceberg table.
--
  

-- Create a UC-managed Iceberg table.
CREATE TABLE main.retail.orders_ice (
    order_id      BIGINT NOT NULL,
    customer_id   BIGINT NOT NULL,
    order_date    DATE,
    priority      STRING,
    total_amount  DECIMAL(18,2)
)
USING ICEBERG
COMMENT 'Retail orders fact table, UC-managed Iceberg for cross-engine reads.'
TBLPROPERTIES (
    'format-version' = '3',                              -- Iceberg v3, see Section 28.5
    'write.delete.mode' = 'merge-on-read'                -- deletion vectors v2
);

-- All the usual Databricks operations just work.
INSERT INTO main.retail.orders_ice
SELECT * FROM main.retail.orders_snapshot;

SELECT COUNT(*) FROM main.retail.orders_ice;
DESCRIBE EXTENDED main.retail.orders_ice;
DESCRIBE HISTORY main.retail.orders_ice;
