"""
Chapter 36, Listing 36.21 - Four trigger modes, when each fits.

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

from _setup_chapter import bootstrap
bootstrap()  # create catalogs, schemas, and sample tables this chapter uses


# Four trigger modes, when each fits.

# Default: as fast as possible. Good only for demos.
(df.writeStream
   .toTable("bronze_events"))

# Fixed interval: the common production choice.
(df.writeStream
   .trigger(processingTime="60 seconds")    # wake up every minute
   .toTable("bronze_events"))

# Available-now: one micro-batch that processes everything, then stops.
# Good for scheduled batch-ish processing.
(df.writeStream
   .trigger(availableNow=True)
   .toTable("bronze_events"))

# Continuous: experimental sub-second; rarely the right answer in 2026.
# Not covered here.
