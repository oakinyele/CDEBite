variable "aws_region" {
  description = "AWS region where CDEBite infrastructure will be deployed"
  type        = string
  default     = "eu-central-1"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "cdebite"
}

variable "environment" {
  description = "Deployment environment"
  type        = string
  default     = "dev"
}

variable "snowflake_iam_user_arn" {
  description = "AWS IAM user ARN that Snowflake uses to assume the read role (from DESC INTEGRATION)"
  type        = string
}

variable "snowflake_external_id" {
  description = "External ID from the Snowflake storage integration"
  type        = string
  sensitive   = true
}
