"""
Chapter 32 - static validation for every SDP pipeline listing.

The `@dlt.*` decorators only execute inside the Lakeflow SDP runtime.
This script does *not* run the pipeline; it imports each Python listing
through the `_runtime.py` shim (which provides a no-op `dlt`) and checks
that the file is syntactically valid Python and that every `@dlt.table`
or `@dlt.view` function body parses + builds a DataFrame plan when called
with the shim.

What this catches:
  - Python syntax errors in the listing
  - Missing imports
  - PySpark API misuse that would fail even before the SDP runtime sees it

What this does not catch:
  - Anything the SDP runtime validates (LIVE.x referencing missing tables,
    cross-pipeline lineage, expectation policies' effect on writes, etc.)
  - Streaming source resolution (since LIVE.x is resolved by the SDP runtime)

Run:
    cd v3/code/ch32
    python _test_static.py
"""
import importlib.util
import os
import sys
import traceback

sys.path.insert(0, '.')

LISTINGS = [
    "listing_32_01_silver_orders.py",
    "listing_32_03_streaming_table_reads_bronze.py",
    "listing_32_04_materialized_view_aggregates_silver.py",
    "listing_32_05_expectation_policies_same_silver.py",
    "listing_32_09_silver_customers_scd2.py",
    "listing_32_10_silver_orders.py",
    "listing_32_12_retail_silver_gold.py",
    "listing_32_13_silver_customers.py",
    "listing_32_14_silver_orders_enriched.py",
    "listing_32_15_gold_customer_ltv.py",
]


def static_import(fname):
    """Import the listing module; return (status, module_or_error)."""
    mod_name = f"_ch32_{os.path.splitext(fname)[0]}"
    spec = importlib.util.spec_from_file_location(mod_name, fname)
    module = importlib.util.module_from_spec(spec)
    sys.modules[mod_name] = module     # so `@dlt.table` lookups resolve
    try:
        spec.loader.exec_module(module)
    except Exception as e:
        return ("IMPORT_FAIL", f"{type(e).__name__}: {e}")
    return ("IMPORT_OK", module)


def list_top_level_funcs(module):
    return [name for name in dir(module)
            if callable(getattr(module, name)) and not name.startswith("_")
            and getattr(getattr(module, name), "__module__", "") == module.__name__]


def call_decorated_funcs(module, funcs):
    """Call every top-level function in the module to confirm it returns
    something. The `_runtime.dlt` shim makes `@dlt.table` etc. no-ops, so
    calling the wrapped function returns the underlying DataFrame plan.
    """
    issues = []
    for fname in funcs:
        try:
            result = getattr(module, fname)()
            issues.append(f"  ✓ {fname}() -> {type(result).__name__}")
        except Exception as e:
            issues.append(f"  ✗ {fname}() -> {type(e).__name__}: {str(e).splitlines()[0][:160]}")
    return issues


def main():
    print("=" * 80)
    print("Chapter 32 - static import + decorated-function validation")
    print("=" * 80)

    summary = []
    for fname in LISTINGS:
        print(f"\n--- {fname} ---")
        status, payload = static_import(fname)
        if status == "IMPORT_FAIL":
            print(f"  ✗ import failed: {payload}")
            summary.append((fname, "IMPORT_FAIL", payload))
            continue
        module = payload
        funcs = list_top_level_funcs(module)
        print(f"  ✓ imported; top-level funcs: {funcs}")
        results = call_decorated_funcs(module, funcs)
        for line in results:
            print(line)
        n_ok  = sum(1 for r in results if r.lstrip().startswith("✓"))
        n_bad = sum(1 for r in results if r.lstrip().startswith("✗"))
        summary.append((fname, f"{n_ok} ok / {n_bad} bad", None))

    print()
    print("=" * 80)
    print("Summary")
    print("=" * 80)
    for fname, status, err in summary:
        marker = "✓" if "IMPORT_FAIL" not in status and "/ 0 bad" in status else "⚠"
        if "IMPORT_FAIL" in status:
            marker = "✗"
        print(f"  {marker} {fname:<54} {status}")
        if err:
            print(f"      {err}")


if __name__ == "__main__":
    main()
