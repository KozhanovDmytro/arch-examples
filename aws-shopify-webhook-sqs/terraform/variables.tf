variable "aws_region" {
  type        = string
  default     = "eu-central-1"
  description = "AWS region to deploy into"
}

variable "profile" {
  type        = string
  description = "Optional AWS CLI profile name for Terraform to use"
  default     = null
}

variable "environment" {
  type        = string
  description = "Environment name used in resource names"
  default     = "dev"
}

variable "project_name" {
  type        = string
  description = "Project name used in resource names"
  default     = "shopify-webhook"
}

variable "shopify_app_secret" {
  type        = string
  sensitive   = true
  description = "Shopify app client secret used to verify webhook signatures"
}

variable "allowed_shop_domain" {
  type        = string
  description = "Allowed Shopify domain, for example my-store.myshopify.com"
}
