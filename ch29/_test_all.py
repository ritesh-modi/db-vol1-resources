"""
Chapter 29 - test runner for every testable listing.

Reads each .sql listing, rewrites:
  - main.retail.* -> main.ch29_test.*       (sandbox prefix)
  - samples.tpch.orders_normalized -> a CTE that produces the same shape from samples.tpch.orders

Splits into statements, runs via Databricks Connect, reports pass/fail.

Listings or statements skipped:
  - System tables not in this workspace:
      system.predictive_optimization.operations
      system.predictive_optimization.recommendations
  - System tables requiring USE SCHEMA we do not hold:
      system.query.history
      system.billing.usage
  - Admin DDL beyond a developer's privileges:
      ALTER CATALOG main SET PREDICTIVE OPTIMIZATION ENABLED
      ALTER SCHEMA main.retail SET PREDICTIVE OPTIMIZATION ENABLED

Statements that touch the above are matched by simple keyword and skipped
with a clear reason. Everything else runs.

Run:
    cd v3/code/ch29
    python _test_all.py
"""
import re
import sys
sys.path.insert(0, '.')
from _runtime import spark


SANDBOX = "main.ch29_test"


# Substitutions for samples.tpch.orders_normalized (which does not exist).
# Replace with an inline CTE that aliases samples.tpch.orders columns to the
# shape every chapter 29 listing assumes (order_id, customer_id, order_date,
# priority, total_amount).
ORDERS_NORMALIZED_CTE = (
    "("
    "  SELECT o_orderkey AS order_id, o_custkey AS customer_id, "
    "  CAST(o_orderdate AS DATE) AS order_date, o_orderpriority AS priority, "
    "  CAST(o_totalprice AS DECIMAL(18,2)) AS total_amount "
    "  FROM samples.tpch.orders LIMIT 5000"
    ")"
)


# Keyword -> skip reason. A statement containing any of these is skipped
# entirely (not parsed or executed) so the run finishes.
SKIP_KEYWORDS = [
    ("system.predictive_optimization",
     "system.predictive_optimization schema is not provisioned in this workspace"),
    ("system.query.history",
     "system.query.history requires USE SCHEMA system.query (not granted)"),
    ("system.billing.usage",
     "system.billing.usage requires USE SCHEMA system.billing (not granted)"),
    ("ALTER CATALOG",
     "ALTER CATALOG SET PREDICTIVE OPTIMIZATION is an account-admin DDL"),
    ("ALTER SCHEMA main.ch29_test SET PREDICTIVE",
     "ALTER SCHEMA SET PREDICTIVE OPTIMIZATION is a metastore-admin DDL"),
]


TEST_FILES = [
    "listing_29_01_snippet.sql",
    "listing_29_02_step_1_drop_old.sql",
    "listing_29_03_fresh_table_automatic_clustering.sql",
    "listing_29_04_query_1_what_po.sql",
    "listing_29_05_enable_catalog_level_every.sql",
    "listing_29_06_baseline_query_run_twice.sql",
    "listing_29_07_snippet.sql",
    "listing_29_08_time_full_rewrite_skip.sql",
    "listing_29_09_rerun_baseline_query.sql",
    "listing_29_10_verify_po_active_against.sql",
    "listing_29_11_diagnostic_po_not_running.sql",
    "listing_29_12_diagnostic_clustering_key_recommendation.sql",
]


def remap(text):
    """Sandbox-rewrite + orders_normalized substitution."""
    text = re.sub(r"\bmain\.retail\b", SANDBOX, text)
    # samples.tpch.orders_normalized -> inline CTE
    text = re.sub(r"samples\.tpch\.orders_normalized", ORDERS_NORMALIZED_CTE, text)
    return text


def split_statements(text):
    """Strip comment-only lines, split on `;` at statement boundaries."""
    lines = [ln for ln in text.splitlines() if not re.match(r"^\s*--", ln)]
    body = "\n".join(lines)
    return [p.strip() for p in body.split(";") if p.strip()]


def reset_sandbox():
    """Drop + recreate the sandbox schema and seed the orders_legacy table."""
    try:
        spark.sql(f"DROP SCHEMA IF EXISTS {SANDBOX} CASCADE")
    except Exception:
        pass
    spark.sql(f"CREATE SCHEMA IF NOT EXISTS {SANDBOX}")

    # Listings 29.2 / 29.6 / 29.7 / 29.8 / 29.9 / 29.10 reference
    # main.retail.orders_legacy. Seed it from samples.tpch.orders so those
    # listings have something to operate on.
    spark.sql(f"""
        CREATE TABLE {SANDBOX}.orders_legacy
        USING DELTA
        AS
        SELECT
            o_orderkey                          AS order_id,
            o_custkey                           AS customer_id,
            CAST(o_orderdate AS DATE)           AS order_date,
            o_orderpriority                     AS priority,
            CAST(o_totalprice AS DECIMAL(18,2)) AS total_amount
        FROM samples.tpch.orders
        LIMIT 5000
    """)

    # Listing 29.11 references main.retail.some_table as a placeholder.
    # Create an empty stand-in so DESCRIBE statements succeed.
    spark.sql(f"""
        CREATE TABLE {SANDBOX}.some_table (
            id BIGINT, payload STRING
        ) USING DELTA
    """)


def should_skip(stmt):
    """If a statement matches a SKIP_KEYWORDS entry, return the reason."""
    for kw, reason in SKIP_KEYWORDS:
        if kw in stmt:
            return reason
    return None


def run_listing(filename):
    sql = open(filename).read()
    stmts = split_statements(remap(sql))

    results = []
    for i, stmt in enumerate(stmts, 1):
        head = stmt.splitlines()[0][:90]
        reason = should_skip(stmt)
        if reason:
            results.append((i, head, "SKIP", reason))
            continue
        try:
            df = spark.sql(stmt)
            first = stmt.upper().lstrip()
            if first.startswith(("SELECT", "SHOW", "DESCRIBE")):
                rows = df.limit(5).collect()
                results.append((i, head, "PASS", f"{len(rows)} rows" if rows else "0 rows"))
            else:
                results.append((i, head, "PASS", None))
        except Exception as e:
            msg = str(e).splitlines()[0][:220]
            results.append((i, head, "FAIL", msg))
    return results


def main():
    print("=" * 80)
    print(f"Chapter 29 — testing all listings in sandbox {SANDBOX}")
    print("=" * 80)
    print("\n[reset] dropping + recreating sandbox + seed tables")
    reset_sandbox()

    summary = []
    for fname in TEST_FILES:
        print(f"\n{'#' * 80}\n# {fname}\n{'#' * 80}")
        results = run_listing(fname)
        p = sum(1 for r in results if r[2] == "PASS")
        s = sum(1 for r in results if r[2] == "SKIP")
        f = sum(1 for r in results if r[2] == "FAIL")
        for i, head, status, msg in results:
            marker = {"PASS": "  ✓", "SKIP": "  ⊘", "FAIL": "  ✗"}[status]
            extra = f"  ({msg})" if msg else ""
            print(f"{marker} [{i}] {head}{extra}")
        summary.append((fname, p, s, f))

    print()
    print("=" * 80)
    print("Summary")
    print("=" * 80)
    for fname, p, s, f in summary:
        print(f"  {fname:<58} pass={p}  skip={s}  fail={f}")
    print()
    print("Cleanup:")
    print(f"  spark.sql('DROP SCHEMA IF EXISTS {SANDBOX} CASCADE')")


if __name__ == "__main__":
    main()
