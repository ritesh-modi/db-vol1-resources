-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 29, Listing 29.2 - Step 1: drop the old partitioning (if any) and declare the Liquid clustering keys.
--
  

-- Step 1: drop the old partitioning (if any) and declare the Liquid clustering keys.
-- For Delta tables, this is an ALTER TABLE; for Iceberg, the syntax is similar.
ALTER TABLE main.retail.orders_legacy
  CLUSTER BY (customer_id, order_date);

-- At this point no data has moved; future OPTIMIZE runs do the gradual re-layout.
-- A single OPTIMIZE rewrites the files that have drifted; multiple runs fully re-cluster.
OPTIMIZE main.retail.orders_legacy;

-- For a one-shot complete rewrite (rarely needed), FULL forces every file to be touched.
-- This is expensive, only do it when you need the layout settled immediately.
OPTIMIZE main.retail.orders_legacy FULL;

-- If the legacy table had hash partitions, the partitions become invisible to new
-- writes but the old directory structure remains until the next OPTIMIZE sweep.
-- Databricks handles the physical reshuffling behind the scenes; you do not manage it.
