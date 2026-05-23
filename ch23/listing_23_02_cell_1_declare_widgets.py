"""
Chapter 23, Listing 23.2 - Cell 1, declare three widgets at the top of the notebook.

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

# Cell 1, declare three widgets at the top of the notebook.
dbutils.widgets.text("start_date", "2026-01-01", "Start date (YYYY-MM-DD)")
dbutils.widgets.text("end_date",   "2026-03-31", "End date (YYYY-MM-DD)")
dbutils.widgets.multiselect(
    "priorities",
    "1-URGENT",
    ["1-URGENT", "2-HIGH", "3-MEDIUM", "4-NOT SPECIFIED", "5-LOW"],
    "Order priority buckets")

# Cell 2, read the widgets. The returned values are strings.
from pyspark.sql.functions import col, to_date, sum as spark_sum, count
start = dbutils.widgets.get("start_date")
end   = dbutils.widgets.get("end_date")
prio_csv = dbutils.widgets.get("priorities")     # e.g. "1-URGENT" or "1-URGENT,2-HIGH"
priorities = [s.strip() for s in prio_csv.split(",") if s.strip()]

# Cell 3, run the filtered aggregation.
sales = (
    spark.read
    .table("samples.tpch.orders")
    .filter(to_date(col("o_orderdate")).between(start, end))
    .filter(col("o_orderpriority").isin(priorities))
)

summary = (
    sales
    .groupBy("o_orderpriority")
    .agg(
        count("*").alias("n_orders"),
        spark_sum("o_totalprice").alias("total_revenue"))
    .orderBy(col("total_revenue").desc())
)

summary.display()
