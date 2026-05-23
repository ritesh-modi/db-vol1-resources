-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 31, Listing 31.5 - SQL shape: CREATE STREAMING TABLE against a UC Volume source.
--
  

-- SQL shape: CREATE STREAMING TABLE against a UC Volume source.
CREATE OR REFRESH STREAMING TABLE main.retail_bronze.orders
AS
SELECT *
FROM STREAM read_files(
    'abfss://landing@retaildata.dfs.core.windows.net/retail/orders/',
    format => 'csv',
    header => true,
    schemaEvolutionMode => 'addNewColumns'
);

-- Python / SDP shape (Ch 32): same semantics, declared inline.
-- import dlt
-- @dlt.table
-- def bronze_orders():
--     return (spark.readStream
--                   .format("cloudFiles")
--                   .option("cloudFiles.format", "csv")
--                   ...)

-- Inspect it after creation.
DESCRIBE EXTENDED main.retail_bronze.orders;
-- Look for: Source (Auto Loader on abfss://...), Schema, UC properties.
