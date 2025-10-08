# Step Functions State Machine definition

locals {
  sf_definition = jsonencode({
    Comment = "SOR->SOT->SPEC Aggregation and Validation Pipeline",
    StartAt = "RunSORGlue",
    States = {
      RunSORGlue = {
        Type = "Task",
        Resource = "arn:aws:states:::glue:startJobRun",
        Parameters = {
          JobName   = aws_glue_job.sor_job.name,
          Arguments = {
            "--JOB_NAME"      = aws_glue_job.sor_job.name,
            "--SOURCE_BUCKET" = aws_s3_bucket.sor.bucket,
            "--ODATE.$"       = "$.odate"
          }
        },
        ResultPath = "$.sor_job",
        Next = "RunSOTGlue"
      },
      RunSOTGlue = {
        Type = "Task",
        Resource = "arn:aws:states:::glue:startJobRun",
        Parameters = {
          JobName   = aws_glue_job.sot_job.name,
          Arguments = {
            "--SOR_BUCKET" = aws_s3_bucket.sor.bucket,
            "--SOT_BUCKET" = aws_s3_bucket.sot.bucket,
            "--JOB_LANGUAGE" = "python",
            "--ODATE.$"    = "$.odate"
          }
        },
        ResultPath = "$.sot_job",
        Next = "SpecAggregation"
      },
      SpecAggregation = {
        Type = "Task",
        Resource = aws_lambda_function.spec_aggregation.arn,
        ResultPath = "$.spec",
        Next = "PartitionValidation"
      },
      PartitionValidation = {
        Type = "Task",
        Resource = aws_lambda_function.partition_validator.arn,
        ResultPath = "$.validation",
        End = true
      }
    }
  })
}

resource "aws_sfn_state_machine" "pipeline" {
  name     = "${local.name_base}-${var.environment}-pipeline"
  role_arn = aws_iam_role.step_functions.arn
  definition = local.sf_definition
}

# Update lambda env var with state machine ARN
## Removido recurso de atualização; variável adicionada diretamente em lambda.tf

output "state_machine_arn" {
  value = aws_sfn_state_machine.pipeline.arn
}
