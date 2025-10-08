# Lambda packaging via archive_file data sources

data "archive_file" "ingestion_trigger" {
  type        = "zip"
  source_file = "${path.module}/../../lambdas/ingestion_trigger.py"
  output_path = "${path.module}/.build/ingestion_trigger.zip"
}

data "archive_file" "spec_aggregation" {
  type        = "zip"
  source_file = "${path.module}/../../lambdas/spec_aggregation.py"
  output_path = "${path.module}/.build/spec_aggregation.zip"
}

data "archive_file" "partition_validator" {
  type        = "zip"
  source_file = "${path.module}/../../lambdas/partition_validator.py"
  output_path = "${path.module}/.build/partition_validator.zip"
}

resource "aws_lambda_function" "ingestion_trigger" {
  function_name = "${local.name_base}-${var.environment}-ingestion-trigger"
  role          = aws_iam_role.lambda_exec.arn
  handler       = "ingestion_trigger.lambda_handler"
  runtime       = "python3.11"
  filename      = data.archive_file.ingestion_trigger.output_path
  source_code_hash = data.archive_file.ingestion_trigger.output_base64sha256
  timeout       = 60
  environment { 
    variables = {
      STATE_MACHINE_ARN = aws_sfn_state_machine.pipeline.arn
    }
  }
}

resource "aws_lambda_function" "spec_aggregation" {
  function_name = "${local.name_base}-${var.environment}-spec-aggregation"
  role          = aws_iam_role.lambda_exec.arn
  handler       = "spec_aggregation.lambda_handler"
  runtime       = "python3.11"
  filename      = data.archive_file.spec_aggregation.output_path
  source_code_hash = data.archive_file.spec_aggregation.output_base64sha256
  timeout       = 300
  environment {
    variables = {
      SPEC_DATABASE        = "spec_db"
      SPEC_TABLE           = "spec_aggregated"
      SOT_DATABASE         = aws_glue_catalog_database.sot.name
      BUSINESS_DAYS_WINDOW = 5
      SPEC_BUCKET          = aws_s3_bucket.spec.bucket
      ALERTS_TOPIC_ARN     = aws_sns_topic.spec_partition_alerts.arn
      ATHENA_OUTPUT        = "s3://${aws_s3_bucket.spec.bucket}/athena-results/"
      ATHENA_WORKGROUP     = aws_athena_workgroup.spec.name
    }
  }
}

resource "aws_lambda_function" "partition_validator" {
  function_name = "${local.name_base}-${var.environment}-partition-validator"
  role          = aws_iam_role.lambda_exec.arn
  handler       = "partition_validator.lambda_handler"
  runtime       = "python3.11"
  filename      = data.archive_file.partition_validator.output_path
  source_code_hash = data.archive_file.partition_validator.output_base64sha256
  timeout       = 120
  environment {
    variables = {
      SPEC_DATABASE    = "spec_db"
      SPEC_TABLE       = "spec_aggregated"
      ALERTS_TOPIC_ARN = aws_sns_topic.spec_partition_alerts.arn
    }
  }
}

output "lambda_functions" {
  value = {
    ingestion_trigger  = aws_lambda_function.ingestion_trigger.function_name
    spec_aggregation   = aws_lambda_function.spec_aggregation.function_name
    partition_validator = aws_lambda_function.partition_validator.function_name
  }
}
