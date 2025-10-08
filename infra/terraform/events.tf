# S3 -> Lambda ingestion trigger notification

resource "aws_lambda_permission" "allow_s3_invoke_ingestion" {
  statement_id  = "AllowS3InvokeIngestion"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ingestion_trigger.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.sor.arn
}

resource "aws_s3_bucket_notification" "sor_notifications" {
  bucket = aws_s3_bucket.sor.id
  lambda_function {
    lambda_function_arn = aws_lambda_function.ingestion_trigger.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "landing/"
  }
  depends_on = [aws_lambda_permission.allow_s3_invoke_ingestion]
}
