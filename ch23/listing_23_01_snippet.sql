-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 23, Listing 23.1 - extracted listing
--
  

# Cell 1, notebook-scoped dependency, ephemeral to this session.
%pip install duckdb

# Cell 2, bring helper functions from a sibling notebook into the kernel.
# The path is relative to the current notebook's folder.
%run ../_helpers/retail_udfs

# Cell 3, list the contents of a Unity Catalog volume.
%fs ls /Volumes/main/retail/landing/

# Cell 4, switch to SQL and query a managed Delta table.
%sql
SELECT order_priority, COUNT(*) AS n
FROM main.retail.orders
GROUP BY order_priority
ORDER BY n DESC
