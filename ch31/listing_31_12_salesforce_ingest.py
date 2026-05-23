"""
Chapter 31, Listing 31.12 - pipelines/salesforce_ingest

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

# pipelines/salesforce_ingest.py
@dlt.table(name="bronze_salesforce_accounts",
           table_properties={"quality": "bronze"})
def salesforce_accounts():
    return (spark.readStream
         .format("salesforce")
         .option("connection", "retail_salesforce_prod")
         .option("object",     "Account")
         .load())

@dlt.table(name="bronze_salesforce_contacts",
           table_properties={"quality": "bronze"})
def salesforce_contacts():
    return (spark.readStream
         .format("salesforce")
         .option("connection", "retail_salesforce_prod")
         .option("object",     "Contact")
         .load())
