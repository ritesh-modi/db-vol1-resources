# Chapter 27 — Extracted Code Listings

| Listing | File | Type | Description |
|---|---|---|---|
| 27.1 | `listing_27_01_routing_reach_retail_catalog.sql` | sql | UC `GRANT`s to route a service principal to the bronze/silver schemas + landing volume. |
| 27.2 | `listing_27_02_classic_client_credentials_m2m.py` | python | OAuth client-credentials M2M flow against Entra; calls the Databricks REST API as the SP. |
| 27.3 | `listing_27_03_prerequisite_key_vault_exists.sh` | bash | One-time admin: create a KV-backed secret scope + populate the Vault. |
| 27.4 | `listing_27_04_cluster_config_json_view.json` | json | Cluster config that resolves `{{secrets/...}}` syntax at start time. |
| 27.5 | `listing_27_05_create_uc_connection_azure.sql` | sql | `CREATE CONNECTION` to an Azure PostgreSQL DB (lakehouse federation). |
| 27.6 | `listing_27_06_snippet.yml` | yaml | GitHub Actions workflow using federated credentials (OIDC) to deploy a bundle. |
| 27.7 | `listing_27_07_snippet.sql` | sql | Subset of 27.1 — the minimum grants for the ingestion SP. |
| 27.8 | `listing_27_08_create_scope_time_admin.sh` | bash | Create scope + put the Postgres password + grant SP read on the scope. |
| 27.9 | `listing_27_09_lakeflow_job_yaml_fragment.yml` | yaml | DAB YAML fragment: `run_as: service_principal_name`, schedule, task. |
| 27.10 | `listing_27_10_nightly_ingest_runs_inside.py` | python | The ETL the SP actually runs: read landing CSVs, join Postgres reference, append to bronze.orders. |

Runnable companion (added during testing):

| Listing | Runnable file | Notes |
|---|---|---|
| 27.10 | `listing_27_10_runnable.py` | Substitutes Postgres JDBC read with in-memory reference DataFrame; `dbutils.secrets.get(...)` skipped (scope absent); `dbutils.widgets.get(...)` hardcoded. Creates the landing volume, stages a sample CSV, runs the listing's join/clean/append, and verifies the write. |

`_runtime.py` provides local fallbacks for `spark` and `dlt` so the Python
listings import cleanly outside Databricks. `_setup_chapter.py` creates the
`main.retail_bronze` schema (the volume creation is done by the runnable
itself).

---

## Per-listing testability matrix

| # | Testable on a default Databricks workspace? | Reason |
|---|---|---|
| 27.1 / 27.7 | ❌ | `GRANT ... TO sp-retail-etl-prod` requires the SP to exist. Provisioning an Azure AD app + adding it to the workspace is an account-admin action, not a developer flow. Substituting the principal with `current_user()` defeats the chapter's point (least-privilege SP routing). |
| 27.2 | ❌ | Needs `DATABRICKS_CLIENT_ID` + `AZURE_TENANT_ID` + a KV-vended client_secret. TIER B in its header (incurs cost). |
| 27.3 / 27.8 | ❌ | `az keyvault secret set` against `retailprodkv` requires Azure CLI auth and a real Key Vault resource. The `databricks secrets create-scope` line needs the workspace to be in the same tenant as the Vault. |
| 27.4 | ⚙ reference config | The JSON is meant to be POSTed to `/api/2.1/clusters/create`. Submitting it as-is would attempt to create a cluster wired to a `prod-sp/postgres-etl-password` secret that doesn't exist. |
| 27.5 | ❌ | `CREATE CONNECTION ... TYPE POSTGRESQL` needs a real Postgres host + a `prod-sp/retail-ops-pg-password` secret + a `retail_analysts` group. |
| 27.6 / 27.9 | ⚙ deploy-time artifacts | GitHub Actions workflow + DAB YAML — exercised only by `databricks bundle deploy` in a real CI pipeline. |
| 27.10 | ✓ (via `listing_27_10_runnable.py`) | The application logic is decoupled from the infrastructure; substitution unblocks the demo. |

---

## Prerequisites

### 1. Databricks workspace credentials

```bash
export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
export DATABRICKS_TOKEN=dapi...
```

Or load from `.env`:

```bash
set -a && source /Users/riteshmodi/books/new_spark/sparkbook/databricks/.env && set +a
```

### 2. Python environment

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
pip install pyspark databricks-sdk databricks-connect
```

### 3. Workspace state expected

The runnable script creates everything it needs on the fly. The base schema
`main.retail_bronze` is created by `_setup_chapter.py` if missing; the volume
`main.retail_bronze.landing` and the table `main.retail_bronze.orders` are
created by the runnable on first invocation.

If you want to pre-stage just the schema:

```bash
cd /Users/riteshmodi/books/new_spark/sparkbook/databricks/v3/code/ch27
python _setup_chapter.py
```

Note: the chapter setup also tries to ensure a `retail_ops_pg` catalog. That
is intended to be a UC Connection (federation) to a real Postgres, not a
managed catalog; on a fresh workspace creating it as a managed catalog will
either succeed silently (and be meaningless) or be rejected. The runnable
test doesn't need it.

---

## Running the listings

### Listing 27.10 (runnable)

```bash
python listing_27_10_runnable.py
```

Expected output: 5 sample orders read from the staged landing CSV, joined
with 4 in-memory reference stores (one store has no orders, so it gets
filtered out by the inner join), and 5 rows appended to
`main.retail_bronze.orders`. The verify query aggregates by store and
shows totals per region.

### Cleanup

```python
from _runtime import spark
spark.sql("DROP TABLE  IF EXISTS main.retail_bronze.orders")
spark.sql("DROP VOLUME IF EXISTS main.retail_bronze.landing")
# also: delete /Volumes/main/retail_bronze/landing/2026-05-21/ via the UI or SDK
# if main.retail_bronze is unused by other chapters:
spark.sql("DROP SCHEMA IF EXISTS main.retail_bronze CASCADE")
```

---

## Verified test runs

| Listing | Compute | Result | Notes |
|---|---|---|---|
| 27.10 (runnable) | Databricks Connect / serverless | SUCCESS | After three documented substitutions for unavailable infra. |

See `/Users/riteshmodi/books/new_spark/sparkbook/databricks/DATABRICKS_EXECUTION_LESSONS.md`
for the cross-chapter findings catalog.
