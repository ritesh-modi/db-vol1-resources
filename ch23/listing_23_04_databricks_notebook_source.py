"""
Chapter 23, Listing 23.4 - Databricks notebook source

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

# Databricks notebook source
# COMMAND ----------
# MAGIC %md
# MAGIC ## Daily revenue summary
# MAGIC Reads yesterday's orders, aggregates by priority, writes the result.

# COMMAND ----------
from pyspark.sql.functions import col, count, sum as spark_sum

run_date = dbutils.widgets.get("run_date")
sales = (
    spark.read.table("main.retail.orders")
    .filter(col("order_date") == run_date)
)

# COMMAND ----------
summary = (
    sales.groupBy("priority")
    .agg(count("*").alias("n"), spark_sum("total").alias("revenue"))
)
summary.write.mode("overwrite").saveAsTable("main.retail.daily_revenue")

# COMMAND ----------
# MAGIC %sql
# MAGIC SELECT priority, n, revenue FROM main.retail.daily_revenue ORDER BY revenue DESC
