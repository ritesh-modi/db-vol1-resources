"""
Chapter 37, Listing 37.7 - Python notebook: read a metric view as a DataFrame.

The chapter's original draft showed `spark.sql("SELECT * FROM METRIC(view)")`.
That `METRIC(view)` table function does not exist in Databricks SQL.
The shipped pattern is to define metrics as a UC Metric View
(`CREATE METRIC VIEW main.retail.monthly_revenue AS ...`, see Listing 37.1)
and then query it like any other view, optionally with the `MEASURE()`
aggregation to materialize a specific measure expression.

TIER A: runs end-to-end with Databricks credentials set and the
chapter-level bootstrap executed first.

Prerequisites:
    export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
    export DATABRICKS_TOKEN=dapi...
    pip install pyspark databricks-sdk
"""

from _runtime import spark  # injected by Databricks in production
from _setup_chapter import bootstrap
bootstrap()

from pyspark.sql import functions as F

# The metric view returns dimensions + each measure as a column.
# Filters, aggregations, joins work as usual.
monthly_rev = (
    spark.table("main_prod.retail.monthly_revenue")
         .filter(F.col("month") >= "2024-05-01")
         .filter(F.col("month") <  "2026-05-01")
)

# Join to region dimension to compute per-region-per-month features.
regions = spark.table("main_prod.retail.dim_region")
features = (
    monthly_rev
    .join(regions, "region_id", "left")
    .groupBy("region_id", "month")
    .agg(
        # MEASURE(...) lets PySpark address a metric-view measure by its
        # canonical name, so a dimension change upstream doesn't break
        # the downstream feature definition.
        F.expr("MEASURE(revenue)").alias("monthly_revenue"),
        F.expr("MEASURE(orders)").alias("orders_per_month"),
    )
)

# Write the feature table. Downstream ML jobs read this one table; the
# metric definition stays canonical in the metric view.
(features.write
    .mode("overwrite")
    .saveAsTable("main_prod.retail.ml_features_region_monthly"))
