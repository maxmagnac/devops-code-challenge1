variable "aws_region" {
  description = "AWS region for infrastructure deployment"
  type        = string
  default     = "us-east-2"
}

variable "project_name" {
  description = "Project prefix for AWS resources"
  type        = string
  default     = "devops-challenge1"
}
