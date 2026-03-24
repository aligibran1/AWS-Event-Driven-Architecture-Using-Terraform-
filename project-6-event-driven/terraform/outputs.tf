output "s3_bucket_name" { value = module.s3_events.bucket_name }
output "sns_topic_arn" { value = module.sns_sqs.sns_topic_arn }
output "sqs_queue_url" { value = module.sns_sqs.sqs_queue_url }
output "sqs_queue_arn" { value = module.sns_sqs.sqs_queue_arn }
output "dynamodb_table_name" { value = module.dynamodb.table_name }
output "dynamodb_table_arn" { value = module.dynamodb.table_arn }
