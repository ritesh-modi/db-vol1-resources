"""
Chapter 32, Listing 32.9 - pipelines/silver_customers_scd2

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

from _runtime import dlt  # injected by Databricks in production

# pipelines/silver_customers_scd2.py
# Bronze: CDC events from Lakeflow Connect (Ch 31 Section 31.6).
# Each row has an op_type ('insert', 'update', 'delete'), a change_ts, and the row payload.

# Declare the silver target as an empty Streaming Table.
# apply_changes will fill it; do NOT decorate it with @dlt.table.
dlt.create_streaming_table("customers_silver_scd2")

dlt.apply_changes(
    target             = "customers_silver_scd2",
    source             = "LIVE.bronze_customers_cdc",
    keys               = ["customer_id"],           # row identity
    sequence_by        = "change_ts",               # order rows by this
    stored_as_scd_type = 2,                         # keep history (1 = overwrite)
    ignore_null_updates= False,
    apply_as_deletes   = "op_type = 'delete'",      # how to recognise a delete
    except_column_list = ["op_type", "change_ts"],  # strip CDC metadata
)
