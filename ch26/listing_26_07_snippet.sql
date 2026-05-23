-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 26, Listing 26.7 - extracted listing
--
  

ALTER TABLE main.retail.customers
  SET TAGS ('team' = 'retail', 'sensitivity' = 'high');

ALTER TABLE main.retail.customers ALTER COLUMN email
  SET TAGS ('pii_level' = 'email');
ALTER TABLE main.retail.customers ALTER COLUMN phone_number
  SET TAGS ('pii_level' = 'phone');
ALTER TABLE main.retail.customers ALTER COLUMN address
  SET TAGS ('pii_level' = 'address');
