"""
Chapter 31, Listing 31.2 - Same minimal pipeline as Listing 31.1, now with file notification.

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

# Same minimal pipeline as Listing 31.1, now with file notification.
# Prerequisite: Azure resources from the table above exist and role assignments are set.

from pyspark.sql.functions import current_timestamp

landing    = "abfss://landing@retaildata.dfs.core.windows.net/retail/orders/"
checkpoint = "abfss://landing@retaildata.dfs.core.windows.net/_checkpoints/bronze_orders_fn/"
schema_loc = "abfss://landing@retaildata.dfs.core.windows.net/_schemas/bronze_orders_fn/"
target     = "main.retail_bronze.orders_fn"

(spark.readStream
    .format("cloudFiles")
    .option("cloudFiles.format",                  "csv")
    .option("cloudFiles.schemaLocation",          schema_loc)
    .option("cloudFiles.inferColumnTypes",        "true")
    .option("cloudFiles.schemaEvolutionMode",     "addNewColumns")
    .option("cloudFiles.useNotifications",        "true")                           # THE switch
    .option("cloudFiles.subscriptionId",          "<azure-subscription-id>")
    .option("cloudFiles.tenantId",                "<entra-tenant-id>")
    .option("cloudFiles.clientId",                "<databricks-sp-client-id>")
    .option("cloudFiles.clientSecret",            dbutils.secrets.get(
                                                      scope="prod-databricks",
                                                      key="cloudfiles-sp-secret"))
    .option("cloudFiles.resourceGroup",           "retail-rg")
    .option("cloudFiles.queueName",               "retail-landing-queue")
    .option("cloudFiles.eventGridSystemTopicName","retail-landing-topic")
    .option("header", "true")
    .load(landing)
    .withColumn("_ingest_time", current_timestamp())
    .writeStream
    .option("checkpointLocation", checkpoint)
    .trigger(availableNow=True)
    .toTable(target)
)
