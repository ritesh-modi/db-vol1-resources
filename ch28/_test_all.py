"""
Chapter 28 - test runner for every testable listing.

Reads each .sql listing, rewrites its `main.retail*` references to live in
the sandbox prefix `main.ch28_test*`, splits into statements, runs each via
Databricks Connect, reports pass/fail.

Listings deliberately skipped (each has its own infra dependency):
  - 28.4 trino_catalog_definition_etc.txt  (Trino config file, not executable)
  - 28.5 trino_uc_iceberg_tables.sql       (runs in Trino, not Databricks)
  - 28.12 exchange_sp_client_secret.py     (needs SP credentials + DuckDB Iceberg)

Run:
    cd v3/code/ch28
    python _test_all.py
"""
import re
import sys
import traceback
sys.path.insert(0, '.')
from _runtime import spark

SANDBOX_PREFIX = "main.ch28_test"   # replaces "main.retail" in every listing


SKIP = {
    "listing_28_04_trino_catalog_definition_etc.txt": "Trino config, not executable",
    "listing_28_05_trino_uc_iceberg_tables.sql":      "Runs in Trino, not Databricks",
    "listing_28_12_exchange_sp_client_secret.py":     "Needs SP credentials + DuckDB Iceberg ext",
}


# Listing -> ordered list of basename SQL files to test
TEST_FILES = [
    "listing_28_01_pattern_1_create_table.sql",
    "listing_28_02_create_uc_managed_iceberg.sql",
    "listing_28_03_create_table_uniform_enabled.sql",
    "listing_28_06_create_table_uses_every.sql",
    "listing_28_08_snippet.sql",
    "listing_28_09_snippet.sql",
    "listing_28_10_metric_1_total_revenue.sql",
    "listing_28_11_dashboard_widget_genie_space.sql",
    "listing_28_07_create_certified_monthly_revenue.sql",  # after 28.9 + 28.10 setup
    "listing_28_13_query_alice_types.sql",
]


def remap(text):
    """Rewrite production names to sandbox names.

    Done as ordered regex substitutions, longest first so e.g. main.retail_bronze
    is rewritten before main.retail.
    """
    rules = [
        (r"\bmain\.retail_bronze\b", f"{SANDBOX_PREFIX}_bronze"),
        (r"\bmain\.retail_silver\b", f"{SANDBOX_PREFIX}_silver"),
        (r"\bmain\.retail_gold\b",   f"{SANDBOX_PREFIX}_gold"),
        (r"\bmain\.retail\b",        SANDBOX_PREFIX),
    ]
    for pat, repl in rules:
        text = re.sub(pat, repl, text)
    return text


def split_statements(text):
    """Strip comment-only lines and split on `;` at statement boundaries."""
    lines = []
    for ln in text.splitlines():
        if re.match(r"^\s*--", ln):
            continue
        lines.append(ln)
    body = "\n".join(lines)
    return [p.strip() for p in body.split(";") if p.strip()]


def reset_sandbox():
    """Drop sandbox catalogs/schemas so each run starts clean."""
    for s in (f"{SANDBOX_PREFIX}", f"{SANDBOX_PREFIX}_bronze",
              f"{SANDBOX_PREFIX}_silver", f"{SANDBOX_PREFIX}_gold"):
        try:
            spark.sql(f"DROP SCHEMA IF EXISTS {s} CASCADE")
        except Exception:
            pass
    # Recreate empty sandbox schemas so CREATE TABLE has a home.
    for s in (f"{SANDBOX_PREFIX}", f"{SANDBOX_PREFIX}_bronze",
              f"{SANDBOX_PREFIX}_silver", f"{SANDBOX_PREFIX}_gold"):
        spark.sql(f"CREATE SCHEMA IF NOT EXISTS {s}")


def run_listing(filename):
    sql = open(filename).read()
    sql_remapped = remap(sql)
    stmts = split_statements(sql_remapped)

    results = []
    for i, stmt in enumerate(stmts, 1):
        head = stmt.splitlines()[0][:90]
        try:
            df = spark.sql(stmt)
            first = stmt.upper().lstrip()
            if first.startswith(("SELECT", "SHOW", "DESCRIBE")):
                rows = df.limit(5).collect()
                results.append((i, head, "PASS", f"{len(rows)} rows" if rows else "0 rows"))
            else:
                results.append((i, head, "PASS", None))
        except Exception as e:
            msg = str(e).splitlines()[0][:200]
            results.append((i, head, "FAIL", msg))
    return results


def main():
    print("=" * 80)
    print("Chapter 28 — testing all runnable listings in sandbox main.ch28_test*")
    print("=" * 80)

    print("\n[reset] dropping + recreating sandbox schemas")
    reset_sandbox()

    summary = []
    for fname in TEST_FILES:
        print(f"\n{'#' * 80}\n# {fname}\n{'#' * 80}")
        results = run_listing(fname)
        n_pass = sum(1 for r in results if r[2] == "PASS")
        n_fail = sum(1 for r in results if r[2] == "FAIL")
        for i, head, status, msg in results:
            marker = "  ✓" if status == "PASS" else "  ✗"
            extra = f"  ({msg})" if msg else ""
            print(f"{marker} [{i}] {head}{extra}")
        summary.append((fname, n_pass, n_fail))

    print()
    print("=" * 80)
    print("Summary")
    print("=" * 80)
    for fname, p, f in summary:
        print(f"  {fname:<60} pass={p}  fail={f}")
    print()
    print("Skipped listings:")
    for fname, reason in SKIP.items():
        print(f"  {fname:<60} ({reason})")

    print()
    print("Cleanup when done:")
    for s in (f"{SANDBOX_PREFIX}", f"{SANDBOX_PREFIX}_bronze",
              f"{SANDBOX_PREFIX}_silver", f"{SANDBOX_PREFIX}_gold"):
        print(f"  spark.sql('DROP SCHEMA IF EXISTS {s} CASCADE')")


if __name__ == "__main__":
    main()
