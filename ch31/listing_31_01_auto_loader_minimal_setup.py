"""
Chapter 31, Listing 31.1 - Auto Loader minimal setup, Azure.

Extracted from the chapter generator script.
Deploy / run inside a Databricks workspace; outside Databricks the
_runtime shim provides local fallbacks so this file still imports.

TIER A: runs end-to-end with Databricks credentials set and the
chapter-level bootstrap executed first (this file runs it).

Prerequisites:
    export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
    export DATABRICKS_TOKEN=dapi...
    pip install pyspark databricks-sdk
"""

from _runtime import spark  # injected by Databricks in production

from _setup_chapter import bootstrap
bootstrap()  # create catalogs, schemas, and sample tables this chapter uses

# Auto Loader minimal setup, Azure.
from pyspark.sql.functions import col, current_timestamp

landing    = "abfss://landing@retaildata.dfs.core.windows.net/retail/orders/"
checkpoint = "abfss://landing@retaildata.dfs.core.windows.net/_checkpoints/bronze_orders/"
schema_loc = "abfss://landing@retaildata.dfs.core.windows.net/_schemas/bronze_orders/"
target     = "main.retail_bronze.orders"

(spark.readStream
    .format("cloudFiles")                                 # Auto Loader
    .option("cloudFiles.format", "csv")
    .option("cloudFiles.schemaLocation", schema_loc)      # schema evolution state
    .option("cloudFiles.inferColumnTypes", "true")        # type from data, not all STRING
    .option("cloudFiles.schemaEvolutionMode", "addNewColumns")
    .option("header", "true")
    .load(landing)
    .withColumn("_ingest_time", current_timestamp())      # who-wrote-what audit helper
    .writeStream
    .option("checkpointLocation", checkpoint)
    .trigger(availableNow=True)                           # batch-shaped run; see 31.3
    .toTable(target)
)
