# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.9 - Basic: validate for the default target.
#
# Extracted from the chapter generator script.

# Basic: validate for the default target.
databricks bundle validate

# Validate for a specific target (staging's per-target overrides get applied).
databricks bundle validate --target staging

# Output on success:
#   Name: retail-analytics
#   Target: staging
#   Workspace:
#     Host: https://adb-STAGING_WORKSPACE.azuredatabricks.net
#     User: sp-retail-etl-staging@<tenant>.onmicrosoft.com
#   Validation OK!

# Output on failure (example):
#   Error: unknown field "notebok_path" in resources.jobs.retail_nightly.tasks[0]
#     at databricks.yml line 42
#   Error: variable ${var.pagerduty_webhook_id} referenced but not declared
#     at databricks.yml line 61

# Verbose: print the fully-resolved bundle as JSON (useful for debugging).
databricks bundle validate --target staging --output json > resolved.json
