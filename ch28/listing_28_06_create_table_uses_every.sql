-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 28, Listing 28.6 - Create a table that uses every Iceberg v3 feature.
--
  

-- Create a table that uses every Iceberg v3 feature.
CREATE TABLE main.retail.events_v3 (
    event_id    BIGINT   NOT NULL,
    customer_id BIGINT,
    event_ts    TIMESTAMP,
    payload     VARIANT                             -- semi-structured, v3 type
)
USING ICEBERG
TBLPROPERTIES (
    'format-version'                    = '3',
    'write.row-lineage.enabled'         = 'true',   -- stable row IDs through UPDATEs
    'write.delete.mode'                 = 'merge-on-read',
    'write.delete.deletion-vectors-v2'  = 'true'    -- bitmap deletes
);

-- Query a variant path with no parsing overhead.
-- The `=` operator does not support VARIANT directly (DATATYPE_MISMATCH);
-- cast the variant-extracted value to STRING for predicates.
SELECT
    event_id,
    payload:priority          AS priority,
    payload:store.location    AS store_location
FROM   main.retail.events_v3
WHERE  cast(payload:priority AS STRING) = 'urgent'
  AND  event_ts >= current_timestamp() - INTERVAL 1 DAY;

-- Ask for a row's lineage identifier.
-- Databricks-managed Iceberg exposes the row-lineage id via the metadata
-- column `_metadata.row_id`; there is no `_iceberg_row_id` column.
SELECT _metadata.row_id AS row_id, event_id, payload:order_id
FROM   main.retail.events_v3
LIMIT  10;
