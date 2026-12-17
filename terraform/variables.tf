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