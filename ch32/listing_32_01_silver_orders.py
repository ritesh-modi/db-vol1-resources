"""
Chapter 32, Listing 32.1 - pipelines/silver_orders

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

# pipelines/silver_orders.py
# SDP pipelines ship as Python files you register once in a bundle.
from pyspark.sql.functions import col, to_date

@dlt.table(
    name = "silver_orders",
    comment = "Cleaned orders, one row per order, non-null customer_id.",
    table_properties = {
        "quality": "silver",
        "delta.enableDeletionVectors": "true",
    },
)
def silver_orders():
    return (
        spark.readStream.table("LIVE.bronze_orders")   # LIVE. = another SDP table
             .filter(col("customer_id").isNotNull())
             .withColumn("order_date", to_date(col("order_ts")))
    )
