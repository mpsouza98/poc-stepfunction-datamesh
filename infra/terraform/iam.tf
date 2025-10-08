#############################
# IAM Roles & Policies
#############################

# Lambda execution role (shared by ingestion + spec lambdas)
resource "aws_iam_role" "lambda_exec" {
  name = "${local.name_base}-${var.environment}-lambda-exec"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action = "sts:AssumeRole"
    }]
  })
  tags = local.tags
}

resource "aws_iam_policy" "lambda_policy" {
  name        = "${local.name_base}-${var.environment}-lambda-policy"
  description = "Lambda access to S3 buckets, Glue start, Athena query, SNS publish, logs"
  policy      = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "arn:aws:logs:${var.region}:*:*"
      },
      {
        Effect = "Allow"
        Action = ["s3:GetObject", "s3:PutObject", "s3:ListBucket", "s3:GetBucketLocation"]
        Resource = [
          aws_s3_bucket.sor.arn,
          "${aws_s3_bucket.sor.arn}/*",
          aws_s3_bucket.sot.arn,
            "${aws_s3_bucket.sot.arn}/*",
          aws_s3_bucket.spec.arn,
          "${aws_s3_bucket.spec.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = ["glue:StartJobRun", "glue:GetJobRun", "glue:GetJobRuns"]
        Resource = "*" # Could scope to job ARNs once created
      },
      {
        Effect = "Allow"
        Action = ["athena:StartQueryExecution", "athena:GetQueryExecution", "athena:GetQueryResults"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = ["glue:GetDatabase", "glue:GetDatabases", "glue:GetTable", "glue:GetTables", "glue:CreateTable", "glue:UpdateTable"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = ["sns:Publish"]
        Resource = aws_sns_topic.spec_partition_alerts.arn
      }
      ,{
        Effect = "Allow"
        Action = ["states:StartExecution"]
        Resource = aws_sfn_state_machine.pipeline.arn
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_attach" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

# Glue Job Role
resource "aws_iam_role" "glue_job" {
  name = "${local.name_base}-${var.environment}-glue-job"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = { Service = "glue.amazonaws.com" }
      Action = "sts:AssumeRole"
    }]
  })
  tags = local.tags
}

resource "aws_iam_policy" "glue_job_policy" {
  name        = "${local.name_base}-${var.environment}-glue-job-policy"
  description = "Glue job access to S3 buckets and catalog"
  policy      = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["s3:GetObject", "s3:PutObject", "s3:ListBucket", "s3:GetBucketLocation"]
        Resource = [
          aws_s3_bucket.sor.arn,
          "${aws_s3_bucket.sor.arn}/*",
          aws_s3_bucket.sot.arn,
          "${aws_s3_bucket.sot.arn}/*",
          aws_s3_bucket.spec.arn,
          "${aws_s3_bucket.spec.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = ["glue:GetDatabase", "glue:GetDatabases", "glue:GetTable", "glue:GetTables", "glue:CreateTable", "glue:UpdateTable"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "arn:aws:logs:${var.region}:*:*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "glue_job_attach" {
  role       = aws_iam_role.glue_job.name
  policy_arn = aws_iam_policy.glue_job_policy.arn
}

# Step Functions Role
resource "aws_iam_role" "step_functions" {
  name = "${local.name_base}-${var.environment}-step-functions"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = { Service = "states.amazonaws.com" }
      Action = "sts:AssumeRole"
    }]
  })
  tags = local.tags
}

resource "aws_iam_policy" "step_functions_policy" {
  name        = "${local.name_base}-${var.environment}-sf-policy"
  description = "Allow Step Functions to start Glue jobs and invoke Lambdas"
  policy      = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["glue:StartJobRun", "glue:GetJobRun", "glue:GetJobRuns"]
        Resource = "*" # refine after glue job creation
      },
      {
        Effect = "Allow"
        Action = ["lambda:InvokeFunction"]
        Resource = "*" # refine after lambda creation
      },
      {
        Effect = "Allow"
        Action = ["lambda:InvokeFunction"]
        Resource = [
          aws_lambda_function.spec_aggregation.arn,
          aws_lambda_function.partition_validator.arn
        ]
      },
      {
        Effect = "Allow"
        Action = ["events:PutTargets", "events:PutRule", "events:DescribeRule"]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "step_functions_attach" {
  role       = aws_iam_role.step_functions.name
  policy_arn = aws_iam_policy.step_functions_policy.arn
}

# Athena WorkGroup Role (optional separate) - we can reuse lambda role for queries. For demonstration kept minimal.
# (Skipping separate Athena role for simplicity.)

output "iam_roles" {
  value = {
    lambda_exec     = aws_iam_role.lambda_exec.arn
    glue_job        = aws_iam_role.glue_job.arn
    step_functions  = aws_iam_role.step_functions.arn
  }
}
