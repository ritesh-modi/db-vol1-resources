# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 35, Listing 35.14 - ... edit src/retail/transformationsand src/notebooks/retail_nightly/aggregate_gold...
#
# Extracted from the chapter generator script.

git checkout -b feature/gold-ltv
# ... edit src/retail/transformations.py and src/notebooks/retail_nightly/aggregate_gold.py ...
# ... update databricks.yml version: 1.3.0 ...
pytest tests/unit/                      # local unit tests green
ruff check src/ tests/                  # lint clean
databricks bundle validate --target dev # clean locally
git add . && git commit -m "feat: compute customer LTV in gold_orders"
git push origin feature/gold-ltv
