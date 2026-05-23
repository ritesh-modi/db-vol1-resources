"""
Chapter 27, Listing 27.10 - nightly_ingest,  runs inside the Lakeflow Job's cluster as the SP.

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

# nightly_ingest.py ,  runs inside the Lakeflow Job's cluster as the SP.

from pyspark.sql.functions import col, to_date

# Read the Postgres password from the Key Vault-backed scope.
pg_password = dbutils.secrets.get(scope="prod-retail-etl",
                                  key="retail-ops-pg-password")

# Reference-data pull from the operational Postgres database.
reference = (
    spark.read.format("jdbc")
    .option("url",       "jdbc:postgresql://retail-ops.postgres.database.azure.com:5432/retail")
    .option("user",      "etl_svc")
    .option("password",  pg_password)     # value in memory only; never logged, never printed
    .option("dbtable",   "reference.store_list")
    .load()
)

# Read today's landing files from the UC Volume.
run_date = dbutils.widgets.get("run_date")
landing = (
    spark.read.option("header", "true")
    .csv(f"/Volumes/main/retail_bronze/landing/{run_date}/")
)

# Join, clean, write bronze.
cleaned = (
    landing.join(reference, "store_id")
           .withColumn("order_date", to_date(col("order_date")))
)
cleaned.write.mode("append").saveAsTable("main.retail_bronze.orders")

# The job runs nightly. Every read and write lands in system.access.audit
# under the SP's identity. No human has to touch production to keep it going.
