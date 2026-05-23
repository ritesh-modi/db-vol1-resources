# Chapter 34 — Extracted Code Listings

Chapter 34 covers **Databricks Asset Bundles (DAB) and the Databricks CLI**.
The listings are mostly deploy-time artifacts: bash command sequences,
`databricks.yml` bundle configs, Terraform HCL, directory trees. Only one
is real Python application code (34.12) and even that is a destructive
admin operation.

| Listing | File | Type | Description |
|---|---|---|---|
| 34.1 | `listing_34_01_macos_linux_official_installer.sh` | bash | One-line `curl` installer for the Databricks CLI. |
| 34.2 | `listing_34_02_oauth_u2m_human_laptop.sh` | bash | `databricks auth login` U2M interactive flow. |
| 34.3 | `listing_34_03_1_workspace_inventory_what.sh` | bash | Read-only CLI tour: clusters / jobs / catalogs / schemas / tables. |
| 34.4 | `listing_34_04_databricks.yml` | yaml | Minimal `databricks.yml` bundle: one Job, two targets. |
| 34.5 | `listing_34_05_snippet.txt` | tree | Standard repo layout for a DAB bundle. |
| 34.6 | `listing_34_06_databricks_partial_resources_section.yml` | yaml | `resources:` section showing a multi-task Job with `job_clusters`. |
| 34.7 | `listing_34_07_your_repo_root_dev.sh` | bash | Local bundle development loop. |
| 34.8 | `listing_34_08_databricks_complete_targets_section.yml` | yaml | Three targets (dev/staging/prod) with per-target variable overrides. |
| 34.9 | `listing_34_09_basic_validate_default_target.sh` | bash | `databricks bundle validate --target dev`. |
| 34.10 | `listing_34_10_deploy_specific_target.sh` | bash | `databricks bundle deploy --target prod`. |
| 34.11 | `listing_34_11_run_named_job_bundle.sh` | bash | `databricks bundle run <job> --target dev`. |
| 34.12 | `listing_34_12_archive_stale_jobs_weekly.py` | python | **Destructive** weekly sweep that deletes Jobs unused for 30 days. |
| 34.13 | `listing_34_13_step_1_oauth_m2m.sh` | bash | `curl` against Entra for an SP OAuth M2M token. |
| 34.14 | `listing_34_14_retail_platform_main_tf.tf` | hcl | Terraform provisioning of a Databricks workspace + catalog. |
| 34.15 | `listing_34_15_get_merged_version_bundle.sh` | bash | `databricks bundle generate` for an existing job. |
| 34.16 | `listing_34_16_expected.sh` | bash | Expected output for a bundle-generate run. |
| 34.17 | `listing_34_17_deploy_bundle_staging.sh` | bash | CI-style `bundle deploy --target staging`. |
| 34.18 | `listing_34_18_fire_job_override_run.sh` | bash | `databricks jobs run-now` with parameter override. |
| 34.19 | `listing_34_19_run_staging_s_sql.sql` | sql | Post-deploy smoke check against staging gold tables. |

---

## Four real chapter bugs found and fixed in `chapter_34_dab.docx` + on-disk listings

| Listing | Buggy form | Working form | Why |
|---|---|---|---|
| 34.3 | `databricks schemas list --catalog-name main` | `databricks schemas list main` | CLI takes `CATALOG_NAME` as a positional, no `--catalog-name` flag. |
| 34.3 | `databricks tables list --catalog-name main --schema-name retail` | `databricks tables list main retail` | Both positional. |
| 34.4 | `on_failure: [${var.notification_email}]` | `on_failure: ["${var.notification_email}"]` | `databricks bundle validate`: `yaml: did not find expected ',' or ']'`. The `${var.X}` interpolation must be inside a string literal when used in a flow sequence. |
| 34.6 | same as 34.4 | same | Same fix. |
| 34.8 | `notification_email:{ default: retail-dev@corp.com }` | `notification_email: { default: retail-dev@corp.com }` | Missing space after `:`. `bundle validate` warns: "expected map, found string at variables.notification_email:{ default". |

All five edits live in `chapter_34_dab.docx` and the matching on-disk
files. Backup: `chapter_34_dab.precl34fixes.docx.bak`.

---

## Per-listing testability matrix

| # | Tested? | Result | Notes |
|---|---|---|---|
| 34.1 | ⊘ | installer | The Databricks CLI is already installed in this repo's venv (`pip install databricks-cli`). Skip. |
| 34.2 | ⊘ | interactive | `databricks auth login` opens a browser. |
| 34.3 | ⚠ + ✓ after fix | 2 CLI flag bugs fixed | Read-only commands (`clusters list`, `catalogs list`, `schemas list main`, `tables list main retail`) all run cleanly against this workspace. The chapter's `--catalog-name`/`--schema-name` flags don't exist; positional form works. |
| 34.4 | ⚠ + ✓ after fix | YAML now parses | The unquoted `${var.X}` interpolation was rejected. After quoting, `databricks bundle validate` passes the YAML-parse phase. The placeholder host (`adb-DEV_WORKSPACE.azuredatabricks.net`) still errors at the auth phase, as expected. |
| 34.5 | ⊘ | reference tree | Directory layout, no executable content. |
| 34.6 | ⚠ + ✓ after fix | YAML now parses | Same quoting fix as 34.4. |
| 34.7 | ⊘ | bundle CLI | Exercised inside a real bundle directory. |
| 34.8 | ⚠ + ✓ after fix | YAML now parses + variables block correct | The `notification_email:{` missing-space was the bug; YAML parsed the key literally and Databricks CLI warned. |
| 34.9, 34.10, 34.11 | ⊘ | bundle deploy/run | Need a real (non-placeholder) workspace host + bundle structure. |
| 34.12 | ⚠ static-parse only | `ast.parse` ✓ | The listing has **TIER B** warning and runs destructive `w.jobs.delete(...)` at module level. Not executed here. Real validation would be a dry-run mode (refactor `delete` into a flagged code path). |
| 34.13 | ⊘ | needs real SP | `curl` to Entra with `client_credentials`. |
| 34.14 | ⊘ | Terraform | Provisions a workspace + catalog. Out of scope. |
| 34.15-34.18 | ⊘ | bundle CLI | Same as 34.9-34.11. |
| 34.19 | ⊘ | needs staging | Queries `main_staging.retail.gold_orders` which doesn't exist on this workspace. Substitution to `main.retail.orders` would work but defeats the listing's point about per-environment smoke tests. |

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

### 2. Databricks CLI

Already installed in `.venv`:

```bash
$ which databricks
/Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/databricks
$ databricks --version
Databricks CLI v0.299.x
```

### 3. Python environment

```bash
source /Users/riteshmodi/books/new_spark/sparkbook/.venv/bin/activate
pip install pyspark databricks-sdk databricks-connect pyyaml
```

---

## Running the listings safely

### YAML validation (one-shot)

```bash
cd /Users/riteshmodi/books/new_spark/sparkbook/databricks/v3/code/ch34
python -c "
import yaml, pathlib
for f in sorted(pathlib.Path('.').glob('listing_34_*.yml')):
    try:
        list(yaml.safe_load_all(open(f).read()))
        print('PASS', f.name)
    except Exception as e:
        print('FAIL', f.name, str(e).splitlines()[0])
"
```

### Bundle validation (against the real workspace)

Create a temp bundle directory and run `databricks bundle validate`:

```bash
mkdir -p /tmp/ch34_check && cd /tmp/ch34_check
cp /Users/riteshmodi/books/new_spark/sparkbook/databricks/v3/code/ch34/listing_34_04_databricks.yml databricks.yml
# replace the placeholder hosts with your real DATABRICKS_HOST first
databricks bundle validate
```

### Read-only CLI tour (from 34.3, fixed flags)

```bash
databricks clusters list
databricks catalogs list
databricks schemas list main
databricks tables list main retail
```

### Listing 34.12 — DO NOT RUN as-is

The script lists Jobs and deletes any with no run in the last 30 days.
That is destructive even on this workspace. To test the logic safely:

```python
# Patch the script locally to print-only:
#   w.jobs.delete(job_id=job.job_id)
#     ->  print(f"WOULD DELETE job_id={job.job_id} name={job.settings.name}")
```

---

## Verified test runs

| Listing | Check | Result | Notes |
|---|---|---|---|
| 34.3 (after fix) | `databricks catalogs list`, `schemas list main`, `tables list main retail` | ✓ all run, show real workspace data | CLI flag bug `--catalog-name`/`--schema-name` fixed to positional. |
| 34.4, 34.6 (after fix) | `yaml.safe_load` + `databricks bundle validate` (YAML-parse phase) | ✓ parses | Quoted `${var.X}` interpolation. |
| 34.8 (after fix) | `databricks bundle validate` (variables block) | ✓ recognised as map | Missing space added after `notification_email:`. |
| 34.12 | `ast.parse` | ✓ | Module-level deletion not executed. |

See `/Users/riteshmodi/books/new_spark/sparkbook/databricks/DATABRICKS_EXECUTION_LESSONS.md`
for the cross-chapter findings catalog.
