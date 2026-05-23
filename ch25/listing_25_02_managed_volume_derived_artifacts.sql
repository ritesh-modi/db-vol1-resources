-- DEPLOY WITH: run in a DBSQL editor (Databricks SQL workspace) against your warehouse
--
-- Chapter 25, Listing 25.2 - Managed volume for derived artifacts.
--
  

-- Managed volume for derived artifacts.
CREATE VOLUME main.retail.model_artifacts
  COMMENT 'Checkpoints + tokenizers for the LTV model';

-- External volume for an ingestion landing zone.
CREATE EXTERNAL VOLUME main.retail.landing
  LOCATION 'abfss://landing@retailcodata.dfs.core.windows.net/retail/landing/'
  COMMENT 'Vendor drop zone; Auto Loader reads from here';

-- Grant read access to the analyst group on the landing zone.
GRANT READ VOLUME ON VOLUME main.retail.landing TO analysts;

-- Python code uses the /Volumes/ path with no credentials in sight.
# pyspark cell:
from pyspark.sql.functions import input_file_name

sales_files = (
    spark.read
    .option("header", "true")
    .csv("/Volumes/main/retail/landing/vendor_a/")
    .withColumn("source_file", input_file_name())
)

# Save a model artifact to the managed volume.
model.save_pretrained("/Volumes/main/retail/model_artifacts/ltv_v3/")

-- Preview of Chapter 42: hand a volume path to an AI SQL function.
SELECT ai_parse_document(
    file => '/Volumes/main/retail/landing/contracts/2026-Q2/msa.pdf',
    format => 'structured'
);
