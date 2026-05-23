"""
Chapter 27, Listing 27.2 - Classic client-credentials M2M flow (Python).

Extracted from the chapter generator script.
Deploy / run inside a Databricks workspace; outside Databricks the
_runtime shim provides local fallbacks so this file still imports.

TIER B: runs end-to-end with Databricks credentials set and the
chapter-level bootstrap executed first (this file runs it).

Prerequisites:
    export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
    export DATABRICKS_TOKEN=dapi...
    pip install pyspark databricks-sdk

NOTE: this listing provisions or calls managed cloud resources
(endpoints, monitors, feature tables, vector indexes, or similar).
Expect cost for anything long-lived; clean up after use.
"""

from _setup_chapter import bootstrap
bootstrap()  # create catalogs, schemas, and sample tables this chapter uses


# Classic client-credentials M2M flow (Python).
import os
import requests

client_id     = os.environ["DATABRICKS_CLIENT_ID"]       # known at deploy time
client_secret = dbutils.secrets.get(scope="prod-sp",     # read from Key Vault at runtime
                                    key="retail-etl-client-secret")
tenant_id     = os.environ["AZURE_TENANT_ID"]
workspace_url = os.environ["DATABRICKS_HOST"]            # https://adb-123.azuredatabricks.net

# Ask Entra for an OAuth access token scoped to Databricks.
token_resp = requests.post(
    f"https://login.microsoftonline.com/{tenant_id}/oauth2/v2.0/token",
    data={
        "client_id":     client_id,
        "client_secret": client_secret,
        "grant_type":    "client_credentials",
        "scope":         "2ff814a6-3304-4ab8-85cb-cd0e6f879c1d/.default",
    })
access_token = token_resp.json()["access_token"]

# Use the token for any Databricks API call.
r = requests.get(
    f"{workspace_url}/api/2.1/clusters/list",
    headers={"Authorization": f"Bearer {access_token}"})
print(r.status_code, r.json())

# -------------------------------------------------------------------------------
# Workload Identity Federation variant (preferred when the job runs on Azure):
# no client_secret at all. The runtime already presents a federated trust token
# Entra recognizes, and the SDK exchanges that for an access token automatically.
#
#   from azure.identity import DefaultAzureCredential
#   from databricks.sdk import WorkspaceClient
#   w = WorkspaceClient(host=workspace_url, credentials_provider=DefaultAzureCredential())
#   w.clusters.list()
# -------------------------------------------------------------------------------
