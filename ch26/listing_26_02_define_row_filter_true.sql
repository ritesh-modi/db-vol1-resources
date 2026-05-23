-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 26, Listing 26.2 - Define the row filter: returns TRUE for rows the caller is allowed to see.
--
  

-- Define the row filter: returns TRUE for rows the caller is allowed to see.
CREATE OR REPLACE FUNCTION main.retail.region_filter(region_in STRING)
RETURN
  -- Global analysts see everything.
  is_account_group_member('retail_global_analysts')
  OR
  -- Regional analysts see their own region.
  (
    (is_account_group_member('retail_emea_analysts') AND region_in = 'EMEA')
    OR
    (is_account_group_member('retail_apac_analysts') AND region_in = 'APAC')
    OR
    (is_account_group_member('retail_amer_analysts') AND region_in = 'AMER')
  );

-- Attach the filter to the orders table, bound to the region_id column.
ALTER TABLE main.retail.orders
  SET ROW FILTER main.retail.region_filter ON (region_id);

-- Anyone with SELECT on the table now reads through the filter automatically.
-- A retail_emea_analysts member running:
--   SELECT COUNT(*) FROM main.retail.orders
-- gets back only the rows where region_id matches their analyst group.
