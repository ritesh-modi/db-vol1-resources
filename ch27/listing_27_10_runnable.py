"""
Chapter 27, Listing 27.10 - runnable demonstration.

The book's listing_27_10_nightly_ingest_runs_inside.py reads a Postgres
reference table, joins it against landing-zone CSVs in a UC Volume, and
appends to main.retail_bronze.orders. In production it runs as a service
principal inside a Lakeflow Job, with the Postgres password vended from a
Key Vault-backed secret scope.

This file makes the demo runnable on the author's workspace by substituting
infrastructure that doesn't exist:

  - The Postgres host `retail-ops.postgres.database.azure.com` is fictional.
    We replace `spark.read.format("jdbc")` with an in-memory reference
    DataFrame containing the same `store_id` / store-metadata shape.
  - The secret scope `prod-retail-etl` and key `retail-ops-pg-password` do
    not exist. We skip dbutils.secrets.get() (and document the call).
  - dbutils.widgets only works in a notebook context. We hardcode run_date.
  - The volume main.retail_bronze.landing does not exist yet; we create it
    and stage a one-day CSV before the read.

The join logic, the cleaning step, and the saveAsTable write are unchanged
from the printed listing. Everything below the "===== Demo logic =====" line
matches the chapter listing.

Prerequisites:
    export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
    export DATABRICKS_TOKEN=dapi...
    pip install pyspark databricks-sdk databricks-connect

Run with:
    cd v3/code/ch27
    python listing_27_10_runnable.py
"""
import io

from _runtime import spark
from pyspark.sql.functions import col, to_date
from databricks.sdk import WorkspaceClient


CATALOG       = "main"
SCHEMA        = "retail_bronze"
LANDING_VOL   = f"{CATALOG}.{SCHEMA}.landing"
LANDING_DIR   = f"/Volumes/{CATALOG}/{SCHEMA}/landing"
ORDERS_TABLE  = f"{CATALOG}.{SCHEMA}.orders"
RUN_DATE      = "2026-05-21"   # substitute for dbutils.widgets.get("run_date")


def step0_ensure_schema_and_volume():
    """Create the volume the production job assumes already exists.

    The book's narrative makes the volume a one-time admin setup; here we do
    it inline so the demo runs unattended.
    """
    print(f"[setup] CREATE SCHEMA IF NOT EXISTS {CATALOG}.{SCHEMA}")
    spark.sql(f"CREATE SCHEMA IF NOT EXISTS {CATALOG}.{SCHEMA}")

    print(f"[setup] CREATE VOLUME IF NOT EXISTS {LANDING_VOL}")
    spark.sql(f"""
        CREATE VOLUME IF NOT EXISTS {LANDING_VOL}
        COMMENT 'Daily orders landing zone for the retail ETL.'
    """)


def step1_stage_landing_csv():
    """Stage today's landing file the production job would expect.

    Real ingestion would have an upstream system drop the file; we use the
    SDK files API to put a synthetic one in place. Shape matches the join
    key (store_id) the listing relies on.
    """
    print(f"[setup] write sample landing CSV for run_date={RUN_DATE}")
    w = WorkspaceClient()
    target_dir = f"{LANDING_DIR}/{RUN_DATE}"
    target_csv = f"{target_dir}/orders.csv"

    body = (
        "order_id,store_id,customer_id,order_date,total_amount\n"
        "o10001,s01,c1,2026-05-21,820.00\n"
        "o10002,s02,c2,2026-05-21,150.40\n"
        "o10003,s01,c3,2026-05-21,415.10\n"
        "o10004,s03,c4,2026-05-21,612.05\n"
        "o10005,s02,c5,2026-05-21,77.90\n"
    )
    try:
        w.files.create_directory(target_dir)
    except Exception:
        pass  # already exists
    w.files.upload(target_csv, io.BytesIO(body.encode("utf-8")), overwrite=True)
    print(f"           -> {target_csv} ({len(body)} bytes)")


# ===== Demo logic, mirrors chapter listing below this line =================


def step2_load_postgres_reference():
    """Production: spark.read.format("jdbc") against retail-ops.postgres...

    The Postgres host is fictional; we materialize the same shape in memory.
    The listing reads from a `reference.store_list` table containing
    (store_id, store_name, region). We mirror that schema exactly so the
    downstream join is identical.
    """
    print("[1] (subst.) load reference.store_list from in-memory rows "
          "(production uses Postgres JDBC + secret-vended password)")
    rows = [
        ("s01", "Downtown",    "NW"),
        ("s02", "Uptown",      "NE"),
        ("s03", "Riverside",   "SW"),
        ("s04", "Hilltop",     "SE"),   # unused, exercises the inner-join filter
    ]
    reference = spark.createDataFrame(rows, ["store_id", "store_name", "region"])
    reference.show(truncate=False)
    return reference


def step3_read_landing(run_date):
    """Production: dbutils.widgets.get("run_date") drives the path.

    We pass run_date in directly.
    """
    print(f"[2] read landing CSVs for run_date={run_date}")
    landing = (
        spark.read.option("header", "true")
        .csv(f"{LANDING_DIR}/{run_date}/")
    )
    landing.show(truncate=False)
    return landing


def step4_join_clean_write(landing, reference):
    """The listing's `cleaned = landing.join(reference, 'store_id').withColumn(...)`
    pipeline, unchanged.

    saveAsTable("main.retail_bronze.orders") with mode="append" creates the
    target table on first run and appends rows on subsequent runs. The
    column types are inferred from the DataFrame, so the table grows
    safely.
    """
    print("[3] join + clean + append to main.retail_bronze.orders")
    cleaned = (
        landing.join(reference, "store_id")
               .withColumn("order_date", to_date(col("order_date")))
    )
    cleaned.show(truncate=False)
    cleaned.write.mode("append").saveAsTable(ORDERS_TABLE)
    print(f"           -> {cleaned.count()} rows appended to {ORDERS_TABLE}")


def step5_verify():
    """Read the table back to confirm the ingest landed."""
    print(f"[verify] {ORDERS_TABLE} contents:")
    spark.sql(f"""
        SELECT order_date, store_id, store_name, region,
               COUNT(*) AS n, SUM(total_amount) AS total
        FROM {ORDERS_TABLE}
        WHERE order_date = '{RUN_DATE}'
        GROUP BY order_date, store_id, store_name, region
        ORDER BY total DESC
    """).show(truncate=False)


def main():
    print("=" * 70)
    print("Chapter 27, Listing 27.10 - runnable nightly_ingest demonstration")
    print("=" * 70)
    step0_ensure_schema_and_volume()
    step1_stage_landing_csv()
    print()
    print("== Substitutions taken vs. printed listing:")
    print("   - dbutils.secrets.get(scope='prod-retail-etl', key='...'): SKIPPED (scope absent)")
    print("   - spark.read.format('jdbc') against Postgres:               IN-MEMORY DataFrame")
    print("   - dbutils.widgets.get('run_date'):                          hardcoded '2026-05-21'")
    print()
    reference = step2_load_postgres_reference()
    landing   = step3_read_landing(RUN_DATE)
    step4_join_clean_write(landing, reference)
    step5_verify()
    print()
    print("=" * 70)
    print("Cleanup when finished:")
    print(f"    spark.sql('DROP TABLE IF EXISTS {ORDERS_TABLE}')")
    print(f"    spark.sql('DROP VOLUME IF EXISTS {LANDING_VOL}')")
    print(f"    # (or DROP SCHEMA {CATALOG}.{SCHEMA} CASCADE if no other chapter uses it)")
    print("=" * 70)


if __name__ == "__main__":
    main()
