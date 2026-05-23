-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 37, Listing 37.1 - The metric view is a Unity Catalog object owned by a group.
--
-- Real DDL is `CREATE METRIC VIEW` (with VIEW). Owner is set via
-- `ALTER ... OWNER TO` after creation, not inside the CREATE statement.
-- Tags go in TBLPROPERTIES.

CREATE METRIC VIEW main_prod.retail.monthly_revenue
    COMMENT 'Gross revenue per region per month, excluding refunded orders.'
    TBLPROPERTIES (
        'certified'     = 'true',
        'version'       = '1.2.0',
        'slo_fresh_by'  = '06:00 GMT',
        'pager_channel' = '#retail-oncall'
    )
AS
    SELECT ...;

-- Transfer ownership to the analytics group (an Entra group, persists
-- across staff turnover):
-- ALTER VIEW main_prod.retail.monthly_revenue
--     OWNER TO `retail-analytics@corp.com`;
