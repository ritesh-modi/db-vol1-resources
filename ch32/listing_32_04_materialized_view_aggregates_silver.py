"""
Chapter 32, Listing 32.4 - Materialized View: aggregates silver into gold, recomputed on refresh.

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
# Aliasing `sum`/`min` is mandatory — bare `sum(...)` and `min(...)` here would
# pick up Python's builtins (which iterate over the Column arg and crash with
# `TypeError: unsupported operand type(s) for +: 'int' and 'str'`).
from pyspark.sql.functions import sum as spark_sum, min as spark_min, count, datediff, current_date

# Materialized View: aggregates silver into gold, recomputed on refresh.
@dlt.table(name="gold_customer_ltv")
def gold_customer_ltv():
    return (
        spark.read.table("LIVE.silver_orders")            # BATCH read (no stream)
             .groupBy("customer_id")
             .agg(
                 spark_sum("total_amount").alias("total_spend"),
                 count("*").alias("order_count"),
                 datediff(current_date(), spark_min("order_date")).alias("tenure_days"),
             )
    )
