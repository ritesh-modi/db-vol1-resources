# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.15 - Get the merged version of the bundle.
#
# Extracted from the chapter generator script.

# Get the merged version of the bundle.
git checkout main
git pull origin main
git log -1 --oneline           # sanity check: commit SHA matches the merged PR.

# Set auth for the staging deploy principal. In CI, these come from
# GitHub Actions secrets; on a laptop they live in a 1Password fetch or
# a direnv block.
export DATABRICKS_HOST=https://adb-STAGING_WORKSPACE.azuredatabricks.net
export DATABRICKS_CLIENT_ID=<sp-retail-deploy-staging app id>
export DATABRICKS_CLIENT_SECRET=<pulled from Key Vault>

# Confirm the CLI sees the right identity.
databricks current-user me
# Expected:
#   id: 12345
#   userName: sp-retail-deploy-staging@<tenant>.onmicrosoft.com
