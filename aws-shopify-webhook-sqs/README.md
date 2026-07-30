# AWS Shopify Webhook to SQS

Practice project for receiving Shopify order fulfillment webhooks through API Gateway, verifying the Shopify HMAC in Python Lambda, and enqueueing valid events into SQS.

## Architecture

```mermaid
flowchart LR
    Shopify[Shopify] --> Api[API Gateway HTTP API<br/>POST /webhooks/shopify/orders-fulfilled]
    Api --> Lambda[Python 3.13 Lambda<br/>verify HMAC]
    Lambda --> Queue[SQS standard queue]
    Queue --> DLQ[SQS dead-letter queue]
    Lambda --> Logs[CloudWatch Logs]
    Api --> ApiLogs[API Gateway access logs]
```

API Gateway exposes a public HTTPS endpoint and forwards requests to Lambda with payload format version `2.0`. Lambda verifies the Shopify HMAC before sending the raw request body to SQS.

## Shopify HMAC Verification

Shopify signs webhook requests with the app client secret and sends the Base64 HMAC in `X-Shopify-Hmac-Sha256`. The Lambda calculates:

```python
hmac.new(secret.encode("utf-8"), raw_body, hashlib.sha256).digest()
```

It Base64-encodes the digest and compares it with `hmac.compare_digest()`. The secret and calculated signature are never logged.

The raw body matters because HMAC is calculated over the exact bytes Shopify sent. Trimming, pretty-printing, or re-serializing JSON before verification changes the bytes and invalidates the signature. This Lambda uses `event["body"]`, Base64-decodes it only when `event.get("isBase64Encoded") is True`, and otherwise encodes the body directly as UTF-8 bytes.

## Project Structure

```text
aws-shopify-webhook-sqs/
├── README.md
├── scripts/
│   └── send-valid-webhook.sh
├── lambda/
│   ├── handler.py
│   └── requirements.txt
└── terraform/
    ├── versions.tf
    ├── providers.tf
    ├── variables.tf
    ├── main.tf
    ├── iam.tf
    ├── lambda.tf
    ├── api-gateway.tf
    ├── sqs.tf
    ├── outputs.tf
    └── terraform.tfvars.example
```

## Prerequisites

- AWS CLI configured for the target account
- Terraform 1.6 or newer
- Python 3.13, or Python 3.11+ for local tests
- OpenSSL
- curl

## Run Tests

```bash
cd aws-shopify-webhook-sqs/lambda
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pytest
```

## Deploy

If you want Terraform to use an AWS CLI profile, set `TF_VAR_profile` before running Terraform:

```bash
export TF_VAR_profile="your-aws-cli-profile"
```

You can also set `profile = "your-aws-cli-profile"` in `terraform.tfvars`. If neither is set, Terraform uses the default AWS credential chain, including `AWS_PROFILE`, environment credentials, and instance or role credentials.

```bash
cd aws-shopify-webhook-sqs/terraform
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

After apply, Terraform outputs `webhook_url`.

## Valid Webhook Test

```bash
cd aws-shopify-webhook-sqs
export WEBHOOK_URL="$(cd terraform && terraform output -raw webhook_url)"
export SHOPIFY_APP_SECRET="replace-with-your-shopify-app-client-secret"
./scripts/send-valid-webhook.sh
```

Expected result: HTTP `200` with message `accepted`.

## Inspect SQS Messages

```bash
cd aws-shopify-webhook-sqs/terraform
QUEUE_URL="$(terraform output -raw sqs_queue_url)"
aws sqs receive-message \
  --queue-url "$QUEUE_URL" \
  --max-number-of-messages 1 \
  --wait-time-seconds 20 \
  --message-attribute-names All \
  --attribute-names All
```

The Lambda sends the raw Shopify request body as the SQS message body after signature verification.

## DLQ

The main queue has a redrive policy with `maxReceiveCount = 5`. If a future consumer receives a message repeatedly and does not delete it, SQS moves it to the DLQ. The main queue retains messages for 4 days, and the DLQ retains messages for 14 days.

## Duplicates and Idempotency

Shopify can deliver the same webhook more than once, and SQS standard queues can also deliver duplicates. Preserve `X-Shopify-Webhook-Id` and use it as an idempotency key in any future SQS consumer.

## Terraform State Security

This practice project passes `shopify_app_secret` directly into Lambda environment variables as requested. That means the secret will exist in Terraform state. Protect local and remote Terraform state with appropriate access controls and encryption. Do not commit `terraform.tfvars` or state files.

## Cleanup

```bash
cd aws-shopify-webhook-sqs/terraform
terraform destroy
```
