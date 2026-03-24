module "s3_events" {
  source = "./modules/s3_events"
  
  s3_bucket_name   = var.s3_bucket_name
  project_name     = var.project_name
  environment      = var.environment
}

module "sns_sqs" {
  source = "./modules/sns_sqs"
  
  project_name                    = var.project_name
  environment                     = var.environment
  sqs_visibility_timeout          = var.sqs_visibility_timeout
  sqs_message_retention_period    = var.sqs_message_retention_period
}

module "lambda" {
  source = "./modules/lambda"
  
  project_name          = var.project_name
  environment           = var.environment
  lambda_runtime        = var.lambda_runtime
  lambda_timeout        = var.lambda_timeout
  lambda_memory_size    = var.lambda_memory_size
  s3_bucket_arn         = module.s3_events.bucket_arn
  sns_topic_arn         = module.sns_sqs.sns_topic_arn
  sqs_queue_url         = module.sns_sqs.sqs_queue_url
  dynamodb_table_name   = var.dynamodb_table_name
}

module "dynamodb" {
  source = "./modules/dynamodb"
  
  table_name   = var.dynamodb_table_name
  project_name = var.project_name
  environment  = var.environment
}
