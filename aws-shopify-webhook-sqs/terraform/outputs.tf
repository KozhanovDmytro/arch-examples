output "webhook_url" {
  description = "Full Shopify webhook URL"
  value       = "${aws_apigatewayv2_api.shopify.api_endpoint}/webhooks/shopify/orders-fulfilled"
}

output "sqs_queue_url" {
  description = "Main SQS queue URL"
  value       = aws_sqs_queue.main.url
}

output "sqs_dlq_url" {
  description = "Dead-letter queue URL"
  value       = aws_sqs_queue.dlq.url
}
