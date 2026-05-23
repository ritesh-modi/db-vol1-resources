"""
Chapter 32, Listing 32.5 - Three expectation policies on the same silver table.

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

# Three expectation policies on the same silver table.
from pyspark.sql.functions import col, to_date

@dlt.table(name="silver_orders")
@dlt.expect_or_fail("valid_primary_key", "order_id IS NOT NULL")
@dlt.expect_or_drop("valid_customer_id", "customer_id IS NOT NULL")
@dlt.expect("reasonable_amount", "total_amount > 0 AND total_amount < 1000000")
def silver_orders():
    return (
        spark.readStream.table("LIVE.bronze_orders")
             .withColumn("order_date", to_date(col("order_ts")))
    )
