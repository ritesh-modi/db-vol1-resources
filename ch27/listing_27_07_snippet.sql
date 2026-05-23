-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 27, Listing 27.7 - extracted listing
--
  

GRANT USE CATALOG ON CATALOG main TO `sp-retail-etl-prod`;
GRANT USE SCHEMA ON SCHEMA main.retail_bronze TO `sp-retail-etl-prod`;
GRANT USE SCHEMA ON SCHEMA main.retail_silver TO `sp-retail-etl-prod`;
GRANT CREATE TABLE ON SCHEMA main.retail_bronze TO `sp-retail-etl-prod`;
GRANT CREATE TABLE ON SCHEMA main.retail_silver TO `sp-retail-etl-prod`;
GRANT SELECT, MODIFY ON SCHEMA main.retail_bronze TO `sp-retail-etl-prod`;
GRANT SELECT, MODIFY ON SCHEMA main.retail_silver TO `sp-retail-etl-prod`;
GRANT READ VOLUME ON VOLUME main.retail_bronze.landing TO `sp-retail-etl-prod`;
