-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.8 - One-time full rewrite. Skip this step if you can tolerate PO's gradual approach.
--
  

-- One-time full rewrite. Skip this step if you can tolerate PO's gradual approach.
OPTIMIZE main.retail.orders_legacy FULL;

-- Check the result.
DESCRIBE DETAIL main.retail.orders_legacy;
-- numFiles typically drops from 48,000 to 10,000-15,000 (smaller count, larger files)
-- sizeInBytes may shrink by 10-20% due to better Parquet compression across clusters
