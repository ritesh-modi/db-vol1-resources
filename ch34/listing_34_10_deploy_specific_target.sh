# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.10 - Deploy to a specific target.
#
# Extracted from the chapter generator script.

# Deploy to a specific target.
databricks bundle deploy --target staging

# What you will see (abbreviated):
#   Uploading bundle files to /Workspace/Users/sp-retail-etl-staging/.bundle/retail-analytics...
#   Uploaded 4 notebooks.
#   Deploying resources...
#     Updating job retail_nightly (id: 987654321)
#   Deployment complete!

# Force re-upload of files even if content matches (useful for debugging).
databricks bundle deploy --target staging --force

# Preview the deploy without actually changing state: a "plan" mode.
databricks bundle deploy --target staging --preview

# Preview output lists exactly what the deploy WOULD do:
#   [would create] job retail_nightly_v2
#   [would update] job retail_nightly  (clusters.*.num_workers: 2 -> 4)
#   [would delete] job retail_legacy   (no longer declared in the bundle)
