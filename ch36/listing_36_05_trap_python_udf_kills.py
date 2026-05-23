"""
Chapter 36, Listing 36.5 - The trap: a Python UDF that kills Photon.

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


# The trap: a Python UDF that kills Photon.
from pyspark.sql.functions import udf
from pyspark.sql.types import StringType

@udf(returnType=StringType())                         # <-- the UDF
def normalize_region(r):
    return r.strip().upper() if r else None

df.withColumn("region_clean", normalize_region("region"))  # Photon: off.

# The fix A: use a built-in. Photon handles it natively.
from pyspark.sql.functions import upper, trim
df.withColumn("region_clean", upper(trim("region")))       # Photon: on.

# The fix B: if a UDF is unavoidable, use a Pandas UDF (vectorised).
import pandas as pd
from pyspark.sql.functions import pandas_udf
from pyspark.sql.types import StringType

@pandas_udf(StringType())                             # <-- vectorised UDF
def normalize_region_pd(col: pd.Series) -> pd.Series:
    return col.str.strip().str.upper()

df.withColumn("region_clean", normalize_region_pd("region"))  # Photon-friendly:
#   data crosses the bridge in Arrow batches of thousands, not row-by-row.
