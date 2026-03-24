# Event-Driven Architecture on AWS

A fully asynchronous, decoupled event-driven architecture demonstrating S3 events, Lambda processing, SNS/SQS messaging, and DynamoDB storage.

## Architecture Overview

```
User Upload File
  ↓
S3 Bucket
  ↓
S3 Event Notification
  ↓
Lambda Function (Processor)
  ↓
SNS Topic (Fan-out)
  ↓
SQS Queue (Decouple)
  ↓
Consumer Service
  (Lambda or ECS)
  ↓
DynamoDB (Store Results)
```

## Key Features

### Asynchronous Processing
- S3 triggers Lambda immediately
- Lambda sends to SNS/SQS
- Downstream services consume messages
- No waiting for responses

### Decoupling
- Services don't depend on each other
- SNS fan-out to multiple subscribers
- SQS buffers traffic spikes
- Dead Letter Queue for failed messages

### Scalability
- Lambda scales automatically
- SQS handles traffic bursts
- DynamoDB on-demand scaling
- No capacity planning needed

### Reliability
- Message retry mechanism
- Dead Letter Queue (DLQ)
- Event logging and monitoring
- Guaranteed message delivery

## Architecture Components

### S3 Events
- Trigger on PUT, DELETE, POST
- Invokes Lambda directly
- No polling needed
- Real-time processing

### Lambda Functions
- Triggered by S3 events
- Processes file uploads
- Publishes to SNS
- Logs to CloudWatch

### SNS (Simple Notification Service)
- Fan-out messaging
- Sends to SQS
- Email notifications
- Lambda subscriptions

### SQS (Simple Queue Service)
- Decouples services
- Handles traffic spikes
- Message visibility timeout
- Dead Letter Queue (DLQ)

### DynamoDB
- Stores processing results
- On-demand pricing
- Point-in-time recovery
- Encryption at rest

## Folder Structure

```
project-6-event-driven/
├── terraform/
│   ├── provider.tf
│   ├── variables.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── terraform.tfvars.example
│   └── modules/
│       ├── s3_events/         # S3 bucket + events
│       ├── lambda/             # Lambda functions
│       ├── sns_sqs/            # SNS topic + SQS queue
│       └── dynamodb/           # DynamoDB table
└── README.md
```

## Prerequisites

1. **Terraform** >= 1.0
2. **AWS Account** with IAM permissions
3. **Python 3.11** (for Lambda functions)
4. **AWS CLI** configured

## Deployment Instructions

### Step 1: Prepare Variables
```bash
cd project-6-event-driven/terraform
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars

# Update:
# - s3_bucket_name = "unique-bucket-name"
# - dynamodb_table_name = "event-logs"
```

### Step 2: Deploy
```bash
terraform init
terraform plan
terraform apply
```

## Event Flow

### 1. File Upload to S3
```bash
# User uploads file to S3
aws s3 cp document.pdf s3://my-event-bucket/documents/
```

### 2. S3 Triggers Lambda
- S3 event notifies Lambda
- Lambda function invokes immediately
- Processing begins

### 3. Lambda Processes File
- Reads file from S3
- Parses content
- Validates data
- Publishes to SNS

### 4. SNS Fan-out
- Sends to all subscribers
- Sends to SQS queue
- Sends to email subscribers
- Can send to other Lambda functions

### 5. SQS Message Buffering
- Messages queued for processing
- Handles traffic spikes
- Visibility timeout (5 minutes)
- Retry on failure

### 6. Consumer Processing
- Reads from SQS queue
- Processes message
- Stores in DynamoDB
- Deletes from queue

### 7. DynamoDB Storage
- Stores processing results
- Queryable by file ID
- Retention policies
- Encrypted at rest

## Cost Estimation

Monthly costs (small app):
- **S3:** ~$0.50 (minimal storage)
- **Lambda:** Free tier up to 1M invocations
- **SNS:** ~$0.50 (free for SQS)
- **SQS:** $0.40 per million messages
- **DynamoDB:** ~$1-5 (on-demand pricing)
- **Total:** ~$3-10/month

## Monitoring

### CloudWatch Logs
```bash
# Lambda logs
aws logs tail /aws/lambda/event-driven-app-processor --follow

# View errors
aws logs filter-log-events \
  --log-group-name /aws/lambda/event-driven-app-processor \
  --filter-pattern "ERROR"
```

### DynamoDB Metrics
```bash
aws cloudwatch get-metric-statistics \
  --namespace AWS/DynamoDB \
  --metric-name ConsumedWriteCapacityUnits
```

### SQS Queue Status
```bash
aws sqs get-queue-attributes \
  --queue-url https://sqs.region.amazonaws.com/account/queue-name \
  --attribute-names All
```

## Testing the Pipeline

### 1. Upload Test File
```bash
echo "Test data" > test.txt
aws s3 cp test.txt s3://your-bucket/
```

### 2. Monitor Lambda Execution
```bash
aws logs tail /aws/lambda/event-driven-app-processor --follow
```

### 3. Check SQS Queue
```bash
# Receive message from queue
aws sqs receive-message \
  --queue-url https://sqs.us-east-1.amazonaws.com/123456/queue
```

### 4. Verify DynamoDB Entry
```bash
aws dynamodb scan --table-name event-logs
```

## Event Filtering

### Filter S3 Events by File Type
```hcl
resource "aws_s3_bucket_notification" "main" {
  bucket = aws_s3_bucket.main.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.processor.arn
    events              = ["s3:ObjectCreated:*"]
    filter_prefix       = "documents/"
    filter_suffix       = ".pdf"
  }
}
```

### Use EventBridge for Advanced Filtering
```hcl
resource "aws_cloudwatch_event_rule" "s3_uploads" {
  name        = "s3-pdf-uploads"
  event_bus_name = "default"

  event_pattern = jsonencode({
    source      = ["aws.s3"]
    detail-type = ["Object Created"]
    detail = {
      bucket = {
        name = [aws_s3_bucket.main.id]
      }
      object = {
        key = [{
          prefix = "documents/"
          suffix = ".pdf"
        }]
      }
    }
  })
}
```

## Dead Letter Queue (DLQ)

Handle failed messages:

```bash
# Receive messages from DLQ
aws sqs receive-message \
  --queue-url https://sqs.region.amazonaws.com/account/queue-dlq

# Reprocess from DLQ
aws sqs send-message \
  --queue-url https://sqs.region.amazonaws.com/account/queue \
  --message-body "{message content}"
```

## Retry Logic

### SQS Retry Policy
- Visibility timeout: 300 seconds (5 minutes)
- Max receive count: 3
- Failed messages → DLQ

### Lambda Retry
- Automatic retry on failure
- Exponential backoff
- Max 2 retries
- Dead letter queue

## Troubleshooting

### Lambda Not Triggered
1. Check S3 bucket notification configuration
2. Verify Lambda IAM role has S3 read permissions
3. Check Lambda execution logs

### Messages Stuck in Queue
1. Check consumer is running
2. Verify SQS permissions
3. Check message format is valid

### DynamoDB Write Errors
1. Verify table exists and is active
2. Check IAM permissions
3. Monitor write capacity

## Next Steps

1. **Add EventBridge:** Complex event routing
2. **Add SNS Subscriptions:** Email, SMS notifications
3. **Add Lambda Layers:** Shared dependencies
4. **Add Step Functions:** Orchestrate workflow
5. **Add Data Lake:** Export to S3 for analytics

---

**Version:** 1.0  
**Architecture Pattern:** Event-Driven, Asynchronous  
**AWS Services:** S3, Lambda, SNS, SQS, DynamoDB  
**Scalability:** Automatic  
**Real-world use cases:** File processing, log analysis, image resizing, document conversion
