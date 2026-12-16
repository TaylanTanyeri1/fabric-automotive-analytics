# Bronze: NHTSA recalls (tab-delimited, no header) -> Delta table
# Field layout: https://static.nhtsa.gov/odi/ffdd/rcl/RCL.txt
from pyspark.sql import functions as F

columns = [
    "record_id", "campno", "maketxt", "modeltxt", "yeartxt", "mfgcampno",
    "compname", "mfgname", "bgman", "endman", "rcltypecd", "potaff", "odate",
    "influenced_by", "mfgtxt", "rcdate", "datea", "rpno", "fmvss",
    "desc_defect", "conequence_defect", "corrective_action", "notes",
    "rcl_cmpt_id", "mfr_comp_name", "mfr_comp_desc", "mfr_comp_ptno",
    "do_not_drive", "park_outside",
]

raw = (
    spark.read
    .option("sep", "\t")
    .option("header", False)
    .option("quote", "")  # descriptions contain unbalanced quotes
    .option("recursiveFileLookup", True)
    .csv("Files/nhtsa/recalls/raw")
)

# Fail early if NHTSA changes the layout
assert len(raw.columns) == len(columns), f"Expected {len(columns)} columns, got {len(raw.columns)}"

bronze = (
    raw.toDF(*columns)  # everything stays string in Bronze
    .withColumn("_source_file", F.input_file_name())
    .withColumn("_ingested_at", F.current_timestamp())
)

bronze.write.mode("overwrite").format("delta").saveAsTable("nhtsa_recalls")

df = spark.table("nhtsa_recalls")
print(f"rows: {df.count():,}")
display(df.limit(10))
