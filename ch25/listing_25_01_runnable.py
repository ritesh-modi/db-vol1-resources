"""
Chapter 25, Listing 25.1 - runnable demonstration.

The book's listing_25_01_1_user_runs_query.txt is a 9-step narrative of what
Unity Catalog does behind the scenes when you SELECT from a managed table:
parse -> catalog lookup -> permission check -> token vend -> file read ->
audit log. The narrative itself is pseudocode; nothing executes.

This file makes the demo concrete. It:
  1. Ensures main.retail.raw_orders exists (creates it from samples.tpch.orders).
  2. Runs the exact query from the listing: SELECT * FROM main.retail.raw_orders LIMIT 100
  3. Calls DESCRIBE TABLE EXTENDED to surface the metastore metadata (steps 3-4 of the narrative).
  4. Attempts to query system.access.audit for the SELECT we just ran
     (step 8 of the narrative). Gracefully skips if the caller lacks
     USE SCHEMA on system.access (most workspaces restrict it).
  5. Prints a summary that ties each runtime observation back to a
     numbered step in the narrative.

Prerequisites:
    export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
    export DATABRICKS_TOKEN=dapi...
    pip install pyspark databricks-sdk databricks-connect

Run with:
    cd v3/code/ch25
    python listing_25_01_runnable.py
"""
from _runtime import spark
from pyspark.sql.utils import AnalysisException


def ensure_raw_orders():
    """Step 0 (setup): create main.retail.raw_orders if missing.

    The listing's narrative starts from "User runs a query", which presumes the
    table already exists. We create it from samples.tpch.orders so the demo
    runs unattended on a fresh workspace.
    """
    exists = False
    try:
        spark.sql("DESCRIBE main.retail.raw_orders").take(1)
        exists = True
    except AnalysisException:
        pass

    if not exists:
        spark.sql("CREATE SCHEMA IF NOT EXISTS main.retail")
        spark.sql("""
            CREATE TABLE main.retail.raw_orders
            USING DELTA
            COMMENT 'Raw orders for Chapter 25, Listing 25.1 demo.'
            AS
            SELECT
                o_orderkey       AS order_id,
                o_custkey        AS customer_id,
                o_orderdate      AS order_date,
                o_orderpriority  AS priority,
                o_totalprice     AS total_amount
            FROM samples.tpch.orders
            LIMIT 5000
        """)
        print("[setup] main.retail.raw_orders created (5000 rows).")
    else:
        print("[setup] main.retail.raw_orders already exists, reusing.")


def step1_user_runs_query():
    """Steps 1-7 of the narrative: the actual SELECT.

    Under the hood UC parses, looks up metadata, checks permissions, vends a
    short-lived token, and hands files to the executor. From the user's
    perspective it is one statement.
    """
    print("\n[steps 1-7] SELECT * FROM main.retail.raw_orders LIMIT 100")
    df = spark.sql("SELECT * FROM main.retail.raw_orders LIMIT 100")
    rows = df.collect()
    print(f"           returned {len(rows)} rows")
    df.show(5, truncate=False)


def step3_metadata_lookup():
    """Step 3 of the narrative: surface the metastore record UC consulted.

    DESCRIBE TABLE EXTENDED reads the same metastore entry that UC's catalog
    extension reads during query planning. The format, location, owner, and
    table type all appear here.
    """
    print("\n[step 3] Metastore record UC reads during planning:")
    rows = spark.sql("DESCRIBE TABLE EXTENDED main.retail.raw_orders").collect()
    for r in rows:
        col, dtype, comment = r.col_name, r.data_type, r.comment
        if col in {"Catalog", "Database", "Table", "Type", "Provider", "Location",
                   "Owner", "Is_managed_location", "Comment"} or col.startswith("#"):
            print(f"           {col:<24} = {dtype}")


def step8_audit_log():
    """Step 8 of the narrative: confirm the access landed in system.access.audit.

    Most default workspaces deny USE SCHEMA on system.access. We attempt the
    query but treat permission errors as expected.
    """
    print("\n[step 8] Audit log lookup (system.access.audit):")
    q = """
        SELECT event_time, action_name, request_params.full_name_arg AS target,
               request_params.statement_text AS statement
        FROM system.access.audit
        WHERE service_name = 'unityCatalog'
          AND action_name IN ('getTable', 'createTable')
          AND request_params.full_name_arg = 'main.retail.raw_orders'
        ORDER BY event_time DESC
        LIMIT 5
    """
    try:
        spark.sql(q).show(truncate=False)
        print("           (UC logged the access. Step 9: token expires in ~1 hour.)")
    except Exception as e:
        msg = str(e).splitlines()[0]
        print(f"           SKIP, caller lacks permission: {msg[:160]}")
        print("           (Step 8 still happens server-side; only the read-back is gated.)")


def main():
    print("=" * 70)
    print("Chapter 25, Listing 25.1 - runnable UC query-flow demonstration")
    print("=" * 70)
    ensure_raw_orders()
    step1_user_runs_query()
    step3_metadata_lookup()
    step8_audit_log()
    print("\n" + "=" * 70)
    print("Cleanup when finished:")
    print("    spark.sql('DROP TABLE IF EXISTS main.retail.raw_orders')")
    print("=" * 70)


if __name__ == "__main__":
    main()
