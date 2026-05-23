-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.5 - Extra hints on the metric so Genie can answer varied natural-language questions.
--
  

-- Extra hints on the metric so Genie can answer varied natural-language questions.

ALTER METRIC main_prod.retail.monthly_revenue SET TAGS (
    'genie.synonyms'       = 'revenue,sales,turnover,gross_sales,top_line',
    'genie.example_1'      = 'what was revenue in EMEA last quarter?',
    'genie.example_2'      = 'show monthly sales by region for 2025',
    'genie.example_3'      = 'year over year turnover comparison',
    'genie.hide_dimensions'= 'product_id'   -- hide from Genie autocomplete
);

-- Confirm the tags landed.
SELECT tag_name, tag_value
FROM system.information_schema.metric_tags
WHERE metric_name = 'main_prod.retail.monthly_revenue';
