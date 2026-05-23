"""
Chapter 28, Listing 28.12 - Exchange an SP client secret for an OAuth access token at Entra.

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


import duckdb
import os
import requests

# Exchange an SP client secret for an OAuth access token at Entra.
tenant_id     = os.environ["AZURE_TENANT_ID"]
client_id     = os.environ["DATABRICKS_CLIENT_ID"]
client_secret = os.environ["DATABRICKS_CLIENT_SECRET"]       # from Key Vault for prod
workspace_url = os.environ["DATABRICKS_HOST"]

token = requests.post(
    f"https://login.microsoftonline.com/{tenant_id}/oauth2/v2.0/token",
    data={
        "client_id":     client_id,
        "client_secret": client_secret,
        "grant_type":    "client_credentials",
        "scope":         "https://azuredatabricks.net/.default",
    }).json()["access_token"]

# Connect DuckDB to the UC Iceberg REST Catalog.
con = duckdb.connect()
con.install_extension("iceberg")
con.load_extension("iceberg")

con.execute(f"""
    ATTACH '{workspace_url}/api/2.1/unity-catalog/iceberg-rest' AS uc (
        TYPE ICEBERG,
        ENDPOINT_TYPE 'REST',
        TOKEN '{token}',
        WAREHOUSE 'main'
    );
""")

# Query the UC Iceberg table from DuckDB exactly as if it were local.
result = con.execute("""
    SELECT priority,
           COUNT(*)            AS order_count,
           SUM(total_amount)   AS revenue
    FROM   uc.main.retail_bronze.orders_ice
    WHERE  order_date >= DATE '2026-01-01'
    GROUP BY priority
    ORDER BY revenue DESC
""").fetchall()

for row in result:
    print(row)
