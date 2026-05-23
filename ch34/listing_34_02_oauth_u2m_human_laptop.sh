# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.2 - ---- OAuth U2M (human at a laptop) ----------------------------------------
#
# Extracted from the chapter generator script.

# ---- OAuth U2M (human at a laptop) ----------------------------------------
# One-time interactive login. Opens a browser window; you authenticate as
# yourself via Entra ID. The CLI saves a profile in ~/.databrickscfg under
# the name DEFAULT unless you pass --profile <name>.
databricks auth login \
    --host https://adb-<workspace-id>.azuredatabricks.net

# Or with a named profile so you can switch between workspaces.
databricks auth login \
    --host https://adb-<prod-workspace-id>.azuredatabricks.net \
    --profile prod

# List every profile the CLI knows about.
databricks auth profiles

# Use a specific profile for one command.
databricks --profile prod clusters list

# ---- OAuth M2M (automated, service principal) -----------------------------
# Option A: set environment variables (CI-friendly).
export DATABRICKS_HOST=https://adb-<workspace-id>.azuredatabricks.net
export DATABRICKS_CLIENT_ID=<service-principal-application-id>
export DATABRICKS_CLIENT_SECRET=<service-principal-secret-from-key-vault>

databricks clusters list   # picks up the three env vars

# Option B: a named profile backed by M2M creds in ~/.databrickscfg.
# [cicd-staging]
# host            = https://adb-<staging-ws>.azuredatabricks.net
# client_id       = <sp-app-id>
# client_secret   = <sp-secret>
databricks --profile cicd-staging jobs list
