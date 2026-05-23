# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.17 - Deploy the bundle to staging.
#
# Extracted from the chapter generator script.

# Deploy the bundle to staging.
databricks bundle deploy --target staging

# Output:
#   Uploading bundle files to /Workspace/Users/sp-retail-deploy-staging/.bundle/retail-analytics...
#   Uploaded 6 files.
#   Deploying resources...
#     Updated job retail_nightly (id: 987654321)
#   Deployment complete!
