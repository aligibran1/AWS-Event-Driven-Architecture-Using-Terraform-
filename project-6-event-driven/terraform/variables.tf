variable "aws_region" { type = string; default = "us-east-1" }
variable "project_name" { type = string; default = "event-driven-app" }
variable "environment" { type = string; default = "prod" }
variable "s3_bucket_name" { description = "S3 bucket for file uploads"; type = string }
variable "lambda_runtime" { type = string; default = "python3.11" }
variable "lambda_timeout" { type = number; default = 60 }
variable "lambda_memory_size" { type = number; default = 256 }
variable "dynamodb_table_name" { type = string; default = "event-driven-logs" }
variable "sqs_visibility_timeout" { type = number; default = 300 }
variable "sqs_message_retention_period" { type = number; default = 86400 }
