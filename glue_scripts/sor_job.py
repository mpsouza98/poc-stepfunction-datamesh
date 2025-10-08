import sys
import boto3
from awsglue.utils import getResolvedOptions
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.context import SparkContext

# Placeholder SOR job: reads raw objects (already landed) and writes partitioned curated SOR form
# Assumes input path structure: s3://<sor-bucket>/landing/<odate>/... files
# Output path: s3://<sor-bucket>/curated/ano_rfrc=<YYYY>/mes_rfrc=<MM>/dia_rfrc=<DD>/

def main():
    args = getResolvedOptions(sys.argv, ["JOB_NAME", "SOURCE_BUCKET", "ODATE"])  # ODATE in yyyymmdd
    odate = args["ODATE"]
    year = odate[0:4]
    month = odate[4:6]
    day = odate[6:8]

    sc = SparkContext()
    glue_context = GlueContext(sc)
    spark = glue_context.spark_session
    job = Job(glue_context)
    job.init(args['JOB_NAME'], args)

    source_bucket = args['SOURCE_BUCKET']

    input_path = f"s3://{source_bucket}/landing/{odate}/"
    df = spark.read.option("header", True).csv(input_path)

    # Simple transform placeholder
    df_out = df  # no-op for PoC

    output_path = f"s3://{source_bucket}/curated/ano_rfrc={year}/mes_rfrc={month}/dia_rfrc={day}/"
    df_out.write.mode("overwrite").parquet(output_path)

    job.commit()

if __name__ == "__main__":
    main()
