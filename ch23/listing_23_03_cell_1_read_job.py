"""
Chapter 23, Listing 23.3 - Cell 1, read job parameters.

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

from _setup_chapter import bootstrap
bootstrap()  # create catalogs, schemas, and sample tables this chapter uses


# Cell 1, read job parameters.
dbutils.widgets.text("landing_path", "/Volumes/main/retail/landing/")
dbutils.widgets.text("run_date",     "2026-04-21")
landing = dbutils.widgets.get("landing_path")
run_dt  = dbutils.widgets.get("run_date")

# Cell 2, list what arrived in the UC Volume today.
files = dbutils.fs.ls(f"{landing}{run_dt}/")
for f in files:
    print(f"{f.name:<40}  {f.size:>10} bytes")

# Cell 3, call a helper notebook that validates the files and returns a JSON summary.
result = dbutils.notebook.run(
    "../helpers/validate_landing",
    timeout_seconds=600,
    arguments={"landing_path": landing, "run_date": run_dt})
print("validator returned:", result)

# Cell 4, fetch the Snowflake password from a secret scope.
sf_pwd = dbutils.secrets.get(scope="prod-credentials", key="snowflake-password")
print("secret length:", len(sf_pwd))   # printing the length is fine; the value is redacted.

# Cell 5, write a small summary file back to the volume.
dbutils.fs.put(
    f"{landing}{run_dt}/_SUMMARY.json",
    result,
    overwrite=True)
