-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 36, Listing 36.18 - Add a bloom filter on customer_id.
--
  

-- Add a bloom filter on customer_id.
CREATE BLOOMFILTER INDEX
ON TABLE main_prod.retail.gold_orders
FOR COLUMNS (customer_id OPTIONS (fpp = 0.01, numItems = 10000000));

--   fpp      = 1% false-positive rate (1 in 100 files will be read
--              even though they do not contain the key)
--   numItems = estimate of distinct values in the column

-- Verify the index exists. Note: Databricks SQL has no `SHOW BLOOMFILTER
-- INDEX` statement; that form is rejected by the parser. Use
-- DESCRIBE EXTENDED at the column level to see bloomFilter properties:
DESCRIBE EXTENDED main_prod.retail.gold_orders customer_id;

-- Drop it if you no longer query by that column.
DROP BLOOMFILTER INDEX ON main_prod.retail.gold_orders FOR COLUMNS (customer_id);
