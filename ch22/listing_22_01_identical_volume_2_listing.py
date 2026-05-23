"""
Chapter 22, Listing 22.1 - Identical to Volume 2 Listing 7.3, only the source/sink paths differ.

TIER A: runs end-to-end in any Databricks workspace with default grants.

Prerequisites (set before running):
    export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
    export DATABRICKS_TOKEN=dapi...
    pip install pyspark databricks-sdk

Source:  `samples.tpch.orders`  (present in every workspace by default).
Sink:    `main.default.ch22_revenue_by_priority`  (or the catalog set below).

Change `TARGET_CATALOG` / `TARGET_SCHEMA` if your account does not grant
CREATE TABLE on `main.default`.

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

from pyspark.sql.functions import col, sum as spark_sum, count, avg, round as spark_round


# --- setup: ensure the write target exists and we can use it ---
TARGET_CATALOG = "main"
TARGET_SCHEMA  = "default"
spark.sql(f"USE CATALOG {TARGET_CATALOG}")
spark.sql(f"CREATE SCHEMA IF NOT EXISTS {TARGET_SCHEMA}")
spark.sql(f"USE SCHEMA {TARGET_SCHEMA}")
# --------------------------------------------------------------


# Identical to Volume 2 Listing 7.3, only the source/sink paths differ.
sales = (
    spark.read
    .table("samples.tpch.orders")
    .select(
        col("o_custkey").alias("customer_id"),
        col("o_totalprice").alias("total_amount"),
        col("o_orderdate").alias("order_date"),
        col("o_orderpriority").alias("priority"))
)

print(f"Rows read: {sales.count():,}")
sales.show(5, truncate=False)

# The exact .groupBy(...).agg(...) pipeline from Volume 2 Section 7.3.
revenue_by_priority = (
    sales
    .groupBy("priority")
    .agg(
        count("*").alias("order_count"),
        spark_sum("total_amount").alias("total_revenue"),
        spark_round(avg("total_amount"), 2).alias("avg_order_value"))
    .orderBy(col("total_revenue").desc())
)

revenue_by_priority.show(truncate=False)

# Persist to a UC-managed Delta table.
(
    revenue_by_priority
    .write
    .mode("overwrite")
    .saveAsTable(f"{TARGET_CATALOG}.{TARGET_SCHEMA}.ch22_revenue_by_priority")
)
print(f"Written to {TARGET_CATALOG}.{TARGET_SCHEMA}.ch22_revenue_by_priority")
