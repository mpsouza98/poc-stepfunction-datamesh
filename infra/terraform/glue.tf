# Glue resources: databases, tables (placeholder), jobs

resource "aws_glue_catalog_database" "sor" {
  name = "${local.name_base}_${var.environment}_sor"
}

resource "aws_glue_catalog_database" "sot" {
  name = "${local.name_base}_${var.environment}_sot"
}

# Placeholder tables (we rely on crawler / future creation; keep minimal for PoC)
resource "aws_glue_catalog_table" "sor_sample" {
  name          = "sor_sample"
  database_name = aws_glue_catalog_database.sor.name
  table_type    = "EXTERNAL_TABLE"
  storage_descriptor {
    location      = "s3://${aws_s3_bucket.sor.bucket}/curated/"
    input_format  = "org.apache.hadoop.mapred.TextInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.IgnoreKeyTextOutputFormat"
    ser_de_info {
      name                  = "sor_sample"
      serialization_library = "org.openx.data.jsonserde.JsonSerDe"
    }
    columns {
      name = "processing_date"
      type = "string"
    }
  }
}

resource "aws_glue_catalog_table" "sot_sample" {
  name          = "sot_sample"
  database_name = aws_glue_catalog_database.sot.name
  table_type    = "EXTERNAL_TABLE"
  storage_descriptor {
    location      = "s3://${aws_s3_bucket.sot.bucket}/trusted/"
    input_format  = "org.apache.hadoop.mapred.TextInputFormat"
    output_format = "org.apache.hadoop.hive.ql.io.IgnoreKeyTextOutputFormat"
    ser_de_info {
      name                  = "sot_sample"
      serialization_library = "org.openx.data.jsonserde.JsonSerDe"
    }
    columns {
      name = "processing_date"
      type = "string"
    }
  }
}

# Glue Jobs
resource "aws_glue_job" "sor_job" {
  name     = "${local.name_base}-${var.environment}-sor-job"
  role_arn = aws_iam_role.glue_job.arn
  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.sor.bucket}/_scripts/sor_job.py"
    python_version  = "3"
  }
  default_arguments = {
    "--SOURCE_BUCKET" = aws_s3_bucket.sor.bucket
    "--JOB_LANGUAGE"  = "python"
  }
  glue_version      = "4.0"
  max_retries       = 0
  number_of_workers = 2
  worker_type       = "G.1X"
  execution_property { max_concurrent_runs = 3 }
  depends_on = [aws_iam_role.glue_job]
}

resource "aws_glue_job" "sot_job" {
  name     = "${local.name_base}-${var.environment}-sot-job"
  role_arn = aws_iam_role.glue_job.arn
  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.sot.bucket}/_scripts/sot_job.py"
    python_version  = "3"
  }
  default_arguments = {
    "--SOR_BUCKET"   = aws_s3_bucket.sor.bucket
    "--SOT_BUCKET"   = aws_s3_bucket.sot.bucket
    "--JOB_LANGUAGE" = "python"
  }
  glue_version      = "4.0"
  max_retries       = 0
  number_of_workers = 2
  worker_type       = "G.1X"
  execution_property { max_concurrent_runs = 3 }
}

output "glue_jobs" {
  value = {
    sor_job = aws_glue_job.sor_job.name
    sot_job = aws_glue_job.sot_job.name
  }
}
