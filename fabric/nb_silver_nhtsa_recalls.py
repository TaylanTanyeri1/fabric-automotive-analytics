# Silver: cleaned, typed NHTSA vehicle recalls
# Default lakehouse: lh_silver. lh_bronze must also be attached.
# If lh_bronze has no "dbo" schema, use "lh_bronze.nhtsa_recalls".
from pyspark.sql import functions as F

bronze = spark.table("lh_bronze.dbo.nhtsa_recalls")


def to_date(col):
    return F.expr(f"cast(try_to_timestamp({col}, 'yyyyMMdd') as date)")


make = F.upper(F.trim("maketxt"))

silver = (
    bronze
    .filter(F.col("rcltypecd") == "V")  # vehicles only (no tires, equipment, child seats)
    .select(
        F.col("campno").alias("campaign_id"),
        F.when(make == "K-Z", "KZRV").otherwise(make).alias("make"),
        F.upper(F.trim("modeltxt")).alias("model"),
        F.expr("try_cast(nullif(yeartxt, '9999') as int)").alias("model_year"),
        F.trim(F.split("compname", ":").getItem(0)).alias("component_category"),
        F.col("compname").alias("component"),
        F.col("mfgname").alias("manufacturer"),
        to_date("rcdate").alias("report_date"),
        to_date("odate").alias("owner_notified_date"),
        # campaign-level total repeated on every row: never SUM it across rows
        F.expr("try_cast(potaff as bigint)").alias("campaign_units_affected"),
        F.col("desc_defect").alias("defect_summary"),
    )
    .dropDuplicates()
)

silver.write.mode("overwrite").format("delta").saveAsTable("nhtsa_recalls")

df = spark.table("nhtsa_recalls")
print(f"bronze rows: {bronze.count():,}")
print(f"silver rows: {df.count():,}")
display(df.limit(10))
