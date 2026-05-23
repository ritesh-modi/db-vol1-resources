-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.14 - What are the current clustering keys?
--
  

-- What are the current clustering keys?
DESCRIBE DETAIL main_prod.retail.gold_orders;
-- See the `clusteringColumns` field.

-- How many files is the table organised into? Are they well-clustered?
-- DESCRIBE DETAIL returns one row with all the file-layout columns. On
-- Databricks SQL it is a standalone statement and is NOT usable as a
-- subquery — "SELECT ... FROM (DESCRIBE DETAIL ...)" is a parse error.
DESCRIBE DETAIL main_prod.retail.gold_orders;
-- Columns of interest:
--   numRecords        rows currently in the table
--   numFiles          number of data files (clustering KPI)
--   sizeInBytes       total bytes (divide by 1e9 for GB)
--   minReaderVersion / minWriterVersion   Delta protocol versions

-- A query that benefits from clustering: how many files did it actually read?
-- Run the query, then in the Query Profile look at the scan node:
--   filesRead = 40
--   filesPruned = 1960
--   (out of 2000 total = 98% pruned)

-- Force a re-cluster if the clustering has drifted (after large writes).
-- Predictive Optimization usually does this automatically.
OPTIMIZE main_prod.retail.gold_orders;
