# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 33, Listing 33.25 - Deploy the bundle.
#
# Extracted from the chapter generator script.

# Deploy the bundle.
databricks bundle deploy --target prod

# Trigger one run manually to validate the wiring before the first scheduled run.
databricks jobs run-now --job-id <job-id> --notebook-params '{"run_date":"2026-04-22"}'

# Watch the run-detail page in the Jobs UI:
#   * Bronze -> Silver/Gold -> quality_check finishes
#   * refresh_dashboards runs on success OR alert_oncall runs on fail
#   * Stakeholder email fires at end of successful run
#   * system.workflow.job_run_timeline gains one row; query Section 33.8 reports.
