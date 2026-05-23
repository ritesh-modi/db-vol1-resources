# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.16 - Expected:
#
# Extracted from the chapter generator script.

databricks bundle validate --target staging

# Expected:
#   Name: retail-analytics
#   Target: staging
#   Workspace:
#     Host: https://adb-STAGING_WORKSPACE.azuredatabricks.net
#     User: sp-retail-deploy-staging@<tenant>.onmicrosoft.com
#   Validation OK!

# Preview the concrete changes the deploy WOULD make.
databricks bundle deploy --target staging --preview

# Example preview output:
#   [would update] job retail_nightly
#     +email_notifications.on_failure: ["retail-qa@corp.com"]
#     ~tasks[0].new_cluster.num_workers: 2 -> 4
#     +tasks[3] quality_check_v2
#   [would upload] src/notebooks/retail_nightly/aggregate_gold.py (content changed)
#   [would upload] src/notebooks/quality/quality_check_v2.sql (new file)
