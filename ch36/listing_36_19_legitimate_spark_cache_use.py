"""
Chapter 36, Listing 36.19 - Legitimate Spark cache use: a heavy computation reused many times in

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

# Legitimate Spark cache use: a heavy computation reused many times in
# the same session.
enriched = (
    spark.read.table("main_prod.retail.gold_orders")
         .join(spark.read.table("main_prod.retail.dim_customer"), "customer_id")
         .join(spark.read.table("main_prod.retail.dim_product"),  "product_id")
         .filter("order_date >= '2026-01-01'")
).cache()                              # <-- cache the JOIN result

# First query materialises the cache (slow).
enriched.filter("region_id = 1").count()

# Later queries in the SAME session hit the cache (fast).
enriched.filter("region_id = 2").count()
enriched.groupBy("category").agg({"total_amount": "sum"}).show()

# When you are done, release it. Otherwise it holds memory for the whole
# session and the next heavy operation spills.
enriched.unpersist()
