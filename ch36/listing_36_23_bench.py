"""
Chapter 36, Listing 36.23 - extracted listing

Extracted from the chapter generator script.
Deploy / run inside a Databricks workspace; outside Databricks the
_runtime shim provides local fallbacks so this file still imports.

TIER A: runs end-to-end with Databricks credentials set and the
chapter-level bootstrap executed first (this file runs it).

Prerequisites:
    export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
    export DATABRICKS_TOKEN=dapi...
    pip install pyspark databricks-sdk
"""

from _runtime import spark  # injected by Databricks in production

from _setup_chapter import bootstrap
bootstrap()  # create catalogs, schemas, and sample tables this chapter uses

import time, statistics

def bench(query, warm_runs=1, measured_runs=7, trim=2):
    """Run a query, return median / p95 / raw timings.
    warm_runs: ignored, to populate caches.
    measured_runs: how many times we record the timing.
    trim: drop the trim fastest AND trim slowest before taking stats.
    """
    # Warm-up: fill disk cache, Photon warmup, JIT.
    for _ in range(warm_runs):
        query()
    # Measured runs.
    times = []
    for i in range(measured_runs):
        t0 = time.perf_counter()
        query()
        times.append(time.perf_counter() - t0)
    times.sort()
    trimmed = times[trim:-trim] if trim else times
    return {
        "all_runs_sec": [round(t, 2) for t in times],
        "p50_sec":      round(statistics.median(trimmed), 2),
        "p95_sec":      round(times[int(len(times) * 0.95)], 2),
        "min_sec":      round(min(times), 2),
        "max_sec":      round(max(times), 2),
    }

# A/B usage. Before-fix version and after-fix version, same helper.
def run_before():
    spark.sql('SELECT ... /* no broadcast hint */').collect()
def run_after():
    spark.sql('SELECT /*+ BROADCAST(r) */ ... ').collect()

print("BEFORE:", bench(run_before))
print("AFTER :", bench(run_after))

# Typical output:
# BEFORE: {'all_runs_sec': [38.1, 41.2, 44.3, 45.1, 46.8, 48.2, 51.7],
#          'p50_sec': 45.1, 'p95_sec': 51.7, 'min_sec': 38.1, 'max_sec': 51.7}
# AFTER:  {'all_runs_sec': [ 3.9,  4.1,  4.2,  4.4,  4.6,  4.7,  5.1],
#          'p50_sec':  4.4, 'p95_sec':  5.1, 'min_sec':  3.9, 'max_sec':  5.1}
