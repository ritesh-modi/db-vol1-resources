# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.3 - 1. Workspace inventory: "what clusters exist right now?"
#
# Extracted from the chapter generator script.

# 1. Workspace inventory: "what clusters exist right now?"
databricks clusters list

# 2. Run-time control: fire, check, cancel a Job (Chapter 33).
databricks jobs run-now --job-id 123456789
databricks jobs get-run 987654321
databricks jobs cancel-run 987654321

# 3. Unity Catalog navigation (Chapter 25 + 26).
databricks catalogs list
databricks schemas list main
databricks tables list main retail

# 4. Bundle ops (the main subject of this chapter).
databricks bundle validate --target dev
databricks bundle deploy --target dev
databricks bundle run retail_pipeline --target dev
databricks bundle destroy --target dev       # tear down to start clean

# 5. Files and notebooks.
databricks workspace export /Workspace/Users/me@corp.com/hello.py - --format SOURCE
databricks workspace import_dir ./notebooks /Workspace/Shared/retail --overwrite
