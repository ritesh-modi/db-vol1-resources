# Chapter 30 — Extracted Code Listings

| Listing | File | Type | Description |
|---|---|---|---|
| 30.1 | `listing_30_01_enable_every_system_schema.sql` | sql | Enable every system schema a production account cares about. |
| 30.2 | `listing_30_02_query_1_total_dbu.sql` | sql | Query 1: total DBU spend by team, last 30 days. |
| 30.3 | `listing_30_03_query_1_top_10.sql` | sql | Query 1: top 10 most expensive queries this week. |
| 30.4 | `listing_30_04_query_1_who_read.sql` | sql | Query 1: who read main.finance.salaries in the last quarter. |
| 30.5 | `listing_30_05_query_1_what_downstream.sql` | sql | Query 1: what downstream tables depend on main.retail.bronze.orders? |
| 30.6 | `listing_30_06_query_1_warehouse_start.sql` | sql | Query 1: warehouse start-stop pattern for the retail-dashboards warehouse. |
| 30.7 | `listing_30_07_view_1_top_10.sql` | sql | View 1: top 10 expensive queries, rolling 24 hours. |
| 30.8 | `listing_30_08_migrate_single_hms_table.sql` | sql | Migrate a single HMS table to a UC external table with SYNC. |
| 30.9 | `listing_30_09_managed_migration_rewrites_data.sql` | sql | Managed migration: rewrites the data into UC-managed storage. |
| 30.10 | `listing_30_10_part_list_every_hms.sql` | sql | Part A: list every HMS table with its size and last-modified time. |
| 30.11 | `listing_30_11_dry_run_every_retail.sql` | sql | Dry-run every retail HMS schema. |
| 30.12 | `listing_30_12_template_hot_table_migration.sql` | sql | Template for one hot-table migration. |
| 30.13 | `listing_30_13_identify_every_downstream_consumer.sql` | sql | Identify every downstream consumer of an HMS table to plan the repoint. |
| 30.14 | `listing_30_14_final_comparison_query_hot.sql` | sql | Final comparison query per hot table. |

`_runtime.py` provides local fallbacks for `spark` and `dlt` so Python
listings import cleanly outside Databricks.
