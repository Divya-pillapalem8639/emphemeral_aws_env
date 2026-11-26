variable "aws_region" {
  description = "AWS region where the temporary test server is created"
  type        = string
  default     = "ap-south-1"
}

variable "instance_type" {
  description = "EC2 instance size kept small for AWS Free Tier testing"
  type        = string
  default     = "t3.micro"
}

variable "pr_id" {
  description = "Pull Request ID used to name and tag the temporary server"
  type        = string
  default     = "42"
}

variable "app_env" {
  description = "Environment label passed into the container"
  type        = string
  default     = "ephemeral"
}
