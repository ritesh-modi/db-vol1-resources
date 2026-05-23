# DEPLOY WITH: paste the streaming block into a Python notebook cell and run
# it against a Volume (or ADLS) landing path. The trailing SQL block below
# is a separate verification query — run it as a `%sql` cell, or in a DBSQL
# editor against the same warehouse, AFTER the streaming write completes.
#
# Chapter 31, Listing 31.9 - Rescued-data mode and verification query.
#
# Extracted from the chapter generator script.

from _runtime import spark  # injected by Databricks in production

# Placeholders the reader fills in for their workspace.
landing     = "/Volumes/main/retail/landing/orders/"
schema_loc  = "/Volumes/main/retail/landing/_schema/orders/"
checkpoint  = "/Volumes/main/retail/landing/_checkpoint/orders_rescue/"


# Pipeline with rescued-data mode.
(spark.readStream
    .format("cloudFiles")
    .option("cloudFiles.format",                "csv")
    .option("cloudFiles.schemaLocation",        schema_loc)
    .option("cloudFiles.schemaEvolutionMode",   "rescue")
    .option("cloudFiles.rescuedDataColumn",     "_rescued_data")
    .option("header", "true")
    .load(landing)
    .writeStream
    .option("checkpointLocation", checkpoint)
    .trigger(availableNow=True)
    .toTable("main.retail_bronze.orders_rescue")
)


# Inspect what got rescued. Run this as a separate `%sql` cell or in a
# DBSQL editor against the warehouse:
#
#   SELECT _rescued_data, order_id, customer_id
#   FROM   main.retail_bronze.orders_rescue
#   WHERE  _rescued_data IS NOT NULL
#   LIMIT  20;
#
# Every row has the usual columns PLUS a JSON string in _rescued_data
# containing columns that did not fit the schema:
#   {"new_field": "SURPRISE", "_corrupt_record": null}
