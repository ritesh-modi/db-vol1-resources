# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 33, Listing 33.38 - Local development loop:
#
# Extracted from the chapter generator script.

# Local development loop:
databricks bundle validate --target dev            # syntactic + reference check
pytest tests/                                       # unit tests against pipeline code
databricks bundle deploy --target dev              # push to dev workspace
databricks bundle run retail_nightly_pipeline --target dev   # manual test run

# Promote to staging after green CI:
databricks bundle deploy --target staging

# Promote to prod after staging sign-off:
databricks bundle deploy --target prod
