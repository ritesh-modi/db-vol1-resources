# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 34, Listing 34.1 - macOS / Linux: official installer (uses curl, writes to /usr/local/bin).
#
# Extracted from the chapter generator script.

# macOS / Linux: official installer (uses curl, writes to /usr/local/bin).
curl -fsSL https://raw.githubusercontent.com/databricks/setup-cli/main/install.sh | sh

# Verify (expect 0.230 or later in 2026).
databricks version

# macOS alternative.
brew install databricks

# Windows.
winget install Databricks.DatabricksCLI
