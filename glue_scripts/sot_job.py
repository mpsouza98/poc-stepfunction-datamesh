import sys
from awsglue.utils import getResolvedOptions
from awsglue.context import GlueContext
from awsglue.job import Job
from pyspark.context import SparkContext

# Placeholder SOT job: consumes SOR curated partitions and produces SOT standardized tabelas
# Input path: s3://<sor-bucket>/curated/ano_rfrc=YYYY/mes_rfrc=MM/dia_rfrc=DD/
# Output path: s3://<sot-bucket>/trusted/ano_rfrc=YYYY/mes_rfrc=MM/dia_rfrc=DD/

def main():
    args = getResolvedOptions(sys.argv, ["JOB_NAME", "SOR_BUCKET", "SOT_BUCKET", "ODATE"])  # ODATE in yyyymmdd
    odate = args["ODATE"]
    year = odate[0:4]
    month = odate[4:6]
    day = odate[6:8]

    sc = SparkContext()
    glue_context = GlueContext(sc)
    spark = glue_context.spark_session
    job = Job(glue_context)
    job.init(args['JOB_NAME'], args)

    sor_bucket = args['SOR_BUCKET']
    sot_bucket = args['SOT_BUCKET']

    input_path = f"s3://{sor_bucket}/curated/ano_rfrc={year}/mes_rfrc={month}/dia_rfrc={day}/"
    df = spark.read.parquet(input_path)

    # Sample transformation: Add processing_date column
    from pyspark.sql.functions import lit
    df_out = df.withColumn("processing_date", lit(odate))

    output_path = f"s3://{sot_bucket}/trusted/ano_rfrc={year}/mes_rfrc={month}/dia_rfrc={day}/"
    df_out.write.mode("overwrite").parquet(output_path)

    job.commit()

if __name__ == "__main__":
    main()
