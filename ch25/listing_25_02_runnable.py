"""
Chapter 25, Listing 25.2 - runnable demonstration.

The book's listing_25_02_managed_volume_derived_artifacts.sql mixes four
distinct concepts:
  1. Managed volume creation (main.retail.model_artifacts).
  2. External volume creation pointing to abfss://landing@... (a real Azure
     Data Lake Storage Gen2 path that does not exist in this workspace).
  3. GRANT READ VOLUME on the external volume to an `analysts` group.
  4. Python that reads from /Volumes/.../landing/ and writes to
     /Volumes/.../model_artifacts/, then a Chapter 42 ai_parse_document teaser.

To make it runnable on the author's workspace, this file substitutes the
infrastructure that doesn't exist:

  - Skip CREATE EXTERNAL VOLUME (no ADLS account configured) and instead
    reuse the existing managed volume main.retail.landing seeded by
    _setup_chapter.py. Path semantics are identical, only the storage
    backing differs.
  - Skip GRANT to `analysts` (group does not exist); the volume is already
    accessible to the caller as owner.
  - Skip ai_parse_document (no PDF in the volume, and the function may not
    be enabled).

Everything else, the managed volume creation, the CSV-to-DataFrame read
with input_file_name, and the artifact write, runs against real Unity
Catalog state.

Prerequisites:
    export DATABRICKS_HOST=https://adb-<workspace-id>.<region>.azuredatabricks.net
    export DATABRICKS_TOKEN=dapi...
    pip install pyspark databricks-sdk databricks-connect

Run with:
    cd v3/code/ch25
    python listing_25_02_runnable.py
"""
import io

from _runtime import spark
from pyspark.sql.functions import col
from databricks.sdk import WorkspaceClient


MODEL_VOL  = "main.retail.model_artifacts"   # managed (created here)
LAND_VOL   = "main.retail.landing"           # managed (already exists per _setup_chapter.py)
SAMPLE_DIR = "/Volumes/main/retail/landing/vendor_a"
SAMPLE_CSV = f"{SAMPLE_DIR}/orders_2026_05_21.csv"
MODEL_DIR  = "/Volumes/main/retail/model_artifacts/ltv_v3"
MODEL_MARK = f"{MODEL_DIR}/marker.txt"


def step1_create_model_artifacts_volume():
    """Statement 1 of the original listing: CREATE VOLUME for derived artifacts."""
    print("\n[1] CREATE VOLUME main.retail.model_artifacts (managed)")
    spark.sql(f"""
        CREATE VOLUME IF NOT EXISTS {MODEL_VOL}
        COMMENT 'Checkpoints + tokenizers for the LTV model'
    """)
    print(f"    -> {MODEL_VOL} ready")


def step2_external_volume_substitution():
    """Statement 2 of the original: CREATE EXTERNAL VOLUME ... LOCATION 'abfss://...'.

    Skipped, no ADLS storage credential is configured in this workspace. The
    book's narrative explains that an external volume points to a customer-owned
    storage path; here we reuse the seeded managed volume main.retail.landing
    so the Python-side reads still work.
    """
    print("\n[2] SKIP CREATE EXTERNAL VOLUME (no ADLS path configured).")
    print(f"    Reusing existing managed volume {LAND_VOL} for the read demo.")
    # Sanity check the substitute exists
    spark.sql(f"DESCRIBE VOLUME {LAND_VOL}").show(truncate=False)


def step3_grant_substitution():
    """Statement 3 of the original: GRANT READ VOLUME ... TO analysts.

    Skipped, the `analysts` group does not exist in this workspace. The
    caller is already the volume owner.
    """
    print("\n[3] SKIP GRANT READ VOLUME TO analysts (group does not exist).")


def step4_write_sample_csv():
    """Stage a small CSV inside /Volumes/.../landing/vendor_a/ so the next
    step's spark.read.csv() has something to consume.

    Uses the SDK files API (workspace.files), which writes to volume paths
    without needing dbutils. dbutils.fs.put would also work but is bound to
    notebook context.
    """
    print(f"\n[4] Write sample CSV to {SAMPLE_CSV}")
    w = WorkspaceClient()
    body = (
        "order_id,customer_id,order_date,priority,total_amount\n"
        "o9001,c0,2026-05-20,HIGH,820.00\n"
        "o9002,c1,2026-05-20,LOW,150.40\n"
        "o9003,c2,2026-05-21,MEDIUM,415.10\n"
        "o9004,c3,2026-05-21,HIGH,612.05\n"
    )
    # Ensure the directory exists
    try:
        w.files.create_directory(SAMPLE_DIR)
    except Exception:
        pass  # already exists
    w.files.upload(SAMPLE_CSV, io.BytesIO(body.encode("utf-8")), overwrite=True)
    print(f"    -> wrote {len(body)} bytes")


def step5_read_csv_with_file_name():
    """The Python cell from the original listing: read CSV through /Volumes/ path.

    The point of the listing is that user code never sees credentials, only a
    POSIX-style path. Unity Catalog vends the token behind the scenes.

    Note vs. the printed listing: the original uses `input_file_name()`, which
    UC rejects with UC_COMMAND_NOT_SUPPORTED. The supported equivalent on
    Unity Catalog is the hidden `_metadata.file_path` column. Same semantics,
    UC-compatible.
    """
    print(f"\n[5] Read /Volumes/.../landing/vendor_a/ via spark.read.csv with _metadata.file_path")
    sales_files = (
        spark.read
        .option("header", "true")
        .csv("/Volumes/main/retail/landing/vendor_a/")
        .withColumn("source_file", col("_metadata.file_path"))
    )
    sales_files.show(truncate=False)
    print(f"    -> read {sales_files.count()} rows; source_file shows the"
          " volume-relative path, not a storage URL.")


def step6_save_model_artifact():
    """Listing's model.save_pretrained(...) maps to "write a binary file to
    a managed volume". We use the same SDK files API to drop a marker file.
    """
    print(f"\n[6] Write a placeholder artifact to {MODEL_MARK}")
    w = WorkspaceClient()
    try:
        w.files.create_directory(MODEL_DIR)
    except Exception:
        pass
    w.files.upload(
        MODEL_MARK,
        io.BytesIO(b"ltv_v3_checkpoint_v1, written by listing_25_02_runnable.py\n"),
        overwrite=True,
    )
    info = w.files.get_metadata(MODEL_MARK)
    print(f"    -> wrote {MODEL_MARK} (file_size={getattr(info, 'content_length', '?')})")


def step7_ai_parse_document_skipped():
    """Original closes with ai_parse_document(...) on a PDF.

    Skipped, no PDF is present in the volume and the AI SQL functions are
    workspace-gated. Chapter 42 covers the full setup.
    """
    print("\n[7] SKIP ai_parse_document (no PDF available; Chapter 42 covers setup).")


def main():
    print("=" * 70)
    print("Chapter 25, Listing 25.2 - runnable volumes + IO demonstration")
    print("=" * 70)
    step1_create_model_artifacts_volume()
    step2_external_volume_substitution()
    step3_grant_substitution()
    step4_write_sample_csv()
    step5_read_csv_with_file_name()
    step6_save_model_artifact()
    step7_ai_parse_document_skipped()
    print("\n" + "=" * 70)
    print("Cleanup when finished:")
    print(f"    spark.sql('DROP VOLUME IF EXISTS {MODEL_VOL}')")
    print(f"    # then delete /Volumes/main/retail/landing/vendor_a/ via the UI or SDK")
    print("=" * 70)


if __name__ == "__main__":
    main()
