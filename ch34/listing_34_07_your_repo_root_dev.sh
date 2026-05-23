# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.7 - In your repo root, with the dev profile active.
#
# Extracted from the chapter generator script.

# In your repo root, with the dev profile active.

# Step 1: validate locally (no workspace calls required for syntactic checks).
databricks bundle validate --target dev

# Expected output on success:
#   Name: retail-analytics
#   Target: dev
#   Workspace:
#     Host: https://adb-DEV_WORKSPACE.azuredatabricks.net
#     User: you@corp.com
#   Validation OK!

# Step 2: deploy to dev. Uploads notebooks, creates the Job, applies grants.
databricks bundle deploy --target dev

# Expected output:
#   Uploading bundle files to /Workspace/Users/you@corp.com/.bundle/...
#   Deploying resources...
#     Created job retail_nightly (id: 987654321)
#   Deployment complete!

# Step 3: fire the Job to confirm end-to-end behaviour.
databricks bundle run retail_nightly --target dev

# The command tails the run's logs until the Job terminates, then exits
# non-zero if the run did not succeed.

# Step 4 (cleanup): if things are wrong, destroy the deployed resources
# and start over. Only destroy dev; never destroy prod from a laptop.
databricks bundle destroy --target dev
