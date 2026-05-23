# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 35, Listing 35.17 - The retail-platform-lead cuts the release tag on Friday afternoon.
#
# Extracted from the chapter generator script.

# The retail-platform-lead cuts the release tag on Friday afternoon.
git fetch --all
git checkout main
git pull
git tag -a v1.3.0 -m "Q2 release: LTV calculation + bugfixes"
git push origin v1.3.0
