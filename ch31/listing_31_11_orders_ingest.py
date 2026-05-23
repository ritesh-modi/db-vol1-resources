"""
Chapter 31, Listing 31.11 - pipelines/orders_ingest

Extracted from the chapter generator script.
Deploy / run inside a Databricks workspace; outside Databricks the
_runtime shim provides local fallbacks so this file still imports.

DEPLOY WITH
-----------
This is an SDP pipeline source file. `@dlt.table` decorators
register definitions with the Spark Declarative Pipelines runtime;
`python3 this_file.py` cannot execute them. To run this file, attach
it to an SDP pipeline:

    databricks pipelines create --json '{
        "name": "ch_listing_pipeline",
        "catalog": "main",
        "target": "default",
        "libraries": [{"notebook": {"path": "<path to this file>"}}],
        "continuous": false
    }'
    databricks pipelines start-update --pipeline-id <returned-id>

Or attach it to the chapter's DAB bundle and
`databricks bundle deploy --target dev`.
"""

from _runtime import dlt, spark  # injected by Databricks in production

# pipelines/orders_ingest.py
from pyspark.sql.functions import current_timestamp

@dlt.table(
    name = "bronze_orders",
    comment = "Partner order CSVs ingested hourly via Auto Loader (file-notification).",
    table_properties = {
        "quality": "bronze",
        "delta.enableDeletionVectors": "true",
    },
)
def bronze_orders():
    return (spark.readStream
         .format("cloudFiles")
         .option("cloudFiles.format",                "csv")
         .option("cloudFiles.schemaLocation",        "/tmp/bronze_orders_schema/")
         .option("cloudFiles.inferColumnTypes",      "true")
         .option("cloudFiles.schemaEvolutionMode",   "addNewColumns")
         .option("cloudFiles.useNotifications",      "true")
         .option("cloudFiles.schemaHints",
                 "order_date DATE, total_amount DECIMAL(18,2)")
         .option("header", "true")
         .load("abfss://landing@retaildata.dfs.core.windows.net/retail/orders/")
         .withColumn("_ingest_time", current_timestamp()))
