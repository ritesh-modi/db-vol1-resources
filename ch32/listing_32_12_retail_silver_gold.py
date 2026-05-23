"""
Chapter 32, Listing 32.12 - pipelines/retail_silver_gold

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

# pipelines/retail_silver_gold.py
from pyspark.sql.functions import col, to_date, date_trunc, sum as spark_sum, count, datediff, current_date, min as spark_min

@dlt.table(
    name = "silver_orders",
    comment = "Cleaned order facts; one row per order; nulls filtered or failed.",
    table_properties = {
        "quality": "silver",
        "delta.enableDeletionVectors": "true",
        "delta.feature.typeWidening":  "supported",
        "delta.enableTypeWidening":    "true",
    },
)
@dlt.expect_or_fail("valid_primary_key", "order_id IS NOT NULL")
@dlt.expect_or_drop("valid_customer",    "customer_id IS NOT NULL")
@dlt.expect("reasonable_amount",         "total_amount >= 0 AND total_amount < 10000000")
def silver_orders():
    return (
        spark.readStream.table("LIVE.bronze_orders")
             .withColumn("order_date",  to_date(col("order_ts")))
             .withColumn("order_month", date_trunc("month", col("order_date")))
    )
