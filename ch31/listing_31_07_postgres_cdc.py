"""
Chapter 31, Listing 31.7 - pipelines/postgres_cdc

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

# pipelines/postgres_cdc.py
# Bronze: every row change from Postgres lands here as a separate row.
# Columns include op_type ('insert', 'update', 'delete'), change_ts, and the row payload.
@dlt.table(name="orders_cdc")
def orders_cdc():
    return (spark.readStream
                 .format("postgresql_cdc")
                 .option("connection", "retail_ops_postgres")
                 .option("table",      "public.orders")
                 .load())

# Silver: SCD-2 dimension that keeps every historical state.
dlt.create_streaming_table("orders_history")

dlt.apply_changes(
    target     = "orders_history",
    source     = "orders_cdc",
    keys       = ["order_id"],
    sequence_by= "change_ts",
    stored_as_scd_type = 2,           # keep history (use 1 to overwrite)
    ignore_null_updates = False,
    except_column_list = ["op_type", "change_ts"],
)
