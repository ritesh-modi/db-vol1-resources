"""
Chapter 33, Listing 33.17 - quality_check, in the notebook that runs as the quality-check task.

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

# quality_check.py, in the notebook that runs as the quality-check task.
from pyspark.sql.functions import col

violations = (
    spark.read.table("main.retail.gold_customer_ltv")
         .filter(col("total_spend") < 0)
         .count()
)
verdict = "PASS" if violations == 0 else "FAIL"
dbutils.jobs.taskValues.set(key="verdict",    value=verdict)
dbutils.jobs.taskValues.set(key="violations", value=violations)

# dashboard_refresh.py, downstream task.
verdict = dbutils.jobs.taskValues.get(
    taskKey="quality_check", key="verdict", default="UNKNOWN", debugValue="PASS",
)
if verdict != "PASS":
    raise Exception(f"Upstream quality check did not pass: {verdict}")

# Proceed with refresh.
spark.sql("REFRESH MATERIALIZED VIEW main.retail.gold_customer_ltv")
