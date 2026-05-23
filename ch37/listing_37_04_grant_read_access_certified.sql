-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.4 - Grant read access on a certified metric to the whole BI team.
--
  

-- Grant read access on a certified metric to the whole BI team.
GRANT SELECT
    ON METRIC main_prod.retail.monthly_revenue
    TO `bi-team@corp.com`;

-- List every certified metric in the retail schema.
SELECT metric_name, owner, comment, tags
FROM system.information_schema.metrics
WHERE catalog_name = 'main_prod'
  AND schema_name  = 'retail'
  AND tags['certified'] = 'true'
ORDER BY metric_name;
