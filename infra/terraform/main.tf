# Core resource grouping will be split into dedicated files later if needed

# S3 Buckets for SOR, SOT, SPEC layers
resource "aws_s3_bucket" "sor" {
  bucket = "${local.name_base}-${var.environment}-sor"
  tags   = local.tags
}

resource "aws_s3_bucket_versioning" "sor" {
  bucket = aws_s3_bucket.sor.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket" "sot" {
  bucket = "${local.name_base}-${var.environment}-sot"
  tags   = local.tags
}

resource "aws_s3_bucket_versioning" "sot" {
  bucket = aws_s3_bucket.sot.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket" "spec" {
  bucket = "${local.name_base}-${var.environment}-spec"
  tags   = local.tags
}

resource "aws_s3_bucket_versioning" "spec" {
  bucket = aws_s3_bucket.spec.id
  versioning_configuration { status = "Enabled" }
}

# Default encryption (SSE-S3) for all buckets
resource "aws_s3_bucket_server_side_encryption_configuration" "sor" {
  bucket = aws_s3_bucket.sor.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
resource "aws_s3_bucket_server_side_encryption_configuration" "sot" {
  bucket = aws_s3_bucket.sot.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
resource "aws_s3_bucket_server_side_encryption_configuration" "spec" {
  bucket = aws_s3_bucket.spec.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Block public access
resource "aws_s3_bucket_public_access_block" "sor" {
  bucket                  = aws_s3_bucket.sor.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
resource "aws_s3_bucket_public_access_block" "sot" {
  bucket                  = aws_s3_bucket.sot.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
resource "aws_s3_bucket_public_access_block" "spec" {
  bucket                  = aws_s3_bucket.spec.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# SNS Topic for SPEC partition alerts
resource "aws_sns_topic" "spec_partition_alerts" {
  name = "${local.name_base}-${var.environment}-spec-partition-alerts"
  tags = local.tags
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.enable_sns_email_subscription && length(var.notification_email) > 5 ? 1 : 0
  topic_arn = aws_sns_topic.spec_partition_alerts.arn
  protocol  = "email"
  endpoint  = var.notification_email
}

output "s3_buckets" {
  value = {
    sor  = aws_s3_bucket.sor.bucket
    sot  = aws_s3_bucket.sot.bucket
    spec = aws_s3_bucket.spec.bucket
  }
}

output "sns_spec_partition_alerts_arn" {
  value = aws_sns_topic.spec_partition_alerts.arn
}

output "sor_bucket" { value = aws_s3_bucket.sor.bucket }
output "sot_bucket" { value = aws_s3_bucket.sot.bucket }
output "spec_bucket" { value = aws_s3_bucket.spec.bucket }

# Athena Workgroup for SPEC queries
resource "aws_athena_workgroup" "spec" {
  name = "${local.name_base}_${var.environment}_wg"
  configuration {
    result_configuration {
      output_location = "s3://${aws_s3_bucket.spec.bucket}/athena-results/"
    }
    enforce_workgroup_configuration = true
    publish_cloudwatch_metrics_enabled = true
  }
  tags = local.tags
}
