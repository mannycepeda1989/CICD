terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# -------------------------------------------------------------------------
# AWS RDS Instance
# -------------------------------------------------------------------------
resource "aws_db_instance" "example" {
  identifier                  = "example-db"
  engine                      = "postgres"
  engine_version              = "15.4"
  instance_class              = "db.t3.micro"
  username                    = "dbadmin"
  
  # PASSING High/Medium Severity Checks
  manage_master_user_password         = true  # Passes secret management checks
  storage_encrypted                   = true  # Passes CKV_AWS_16 (High)
  publicly_accessible                 = false # Passes CKV_AWS_17 (High)
  backup_retention_period             = 7     # Passes CKV_AWS_11 (Medium)
  iam_database_authentication_enabled = true  # Passes CKV_AWS_161 (Medium)
  multi_az                            = true  # Passes CKV_AWS_352 (Medium)
  deletion_protection                 = true  # Passes CKV_AWS_133 (Medium)
  enabled_cloudwatch_logs_exports     = ["postgresql", "upgrade"] # Passes CKV_AWS_257 (Medium)
  skip_final_snapshot                 = true

  # FAILING Low (Informational) Severity Checks Intentionally
  auto_minor_version_upgrade   = false # Triggers CKV_AWS_226 (Low: Ensure DB instance gets all minor upgrades automatically)
  monitoring_interval          = 0     # Triggers CKV_AWS_118 (Low: Ensure enhanced monitoring is enabled)
  performance_insights_enabled = false # Triggers CKV_AWS_353 (Low: Ensure performance insights are enabled)
}

# -------------------------------------------------------------------------
# AWS Lambda Function
# -------------------------------------------------------------------------
resource "aws_lambda_function" "example" {
  function_name = "example_lambda"
  role          = aws_iam_role.iam_for_lambda.arn
  handler       = "index.test"
  runtime       = "nodejs18.x"
  filename      = "lambda_function_payload.zip"

  # PASSING High/Medium Severity Checks
  # Placing the Lambda in a VPC passes CKV_AWS_117
  vpc_config {
    subnet_ids         = ["subnet-12345678"]
    security_group_ids = ["sg-12345678"]
  } 

  # FAILING Low (Informational) Severity Checks Intentionally
  # Missing tracing_config block -> Triggers CKV_AWS_50 (Low: Ensure X-ray tracing is enabled)
  # Missing dead_letter_config block -> Triggers CKV_AWS_116 (Low: Ensure function is configured for a DLQ)
  # Missing reserved_concurrent_executions -> Triggers CKV_AWS_115 (Low: Ensure concurrent execution limit is configured)
  # Missing code_signing_config_arn -> Triggers CKV_AWS_272 (Low: Ensure function is configured to validate code-signing)
}

# Minimal IAM Role to satisfy Lambda requirements without triggering wildcard permission alerts
resource "aws_iam_role" "iam_for_lambda" {
  name = "iam_for_lambda"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      },
    ]
  })
}