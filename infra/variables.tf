variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "ami_id" {
  description = "AMI ID for Ubuntu 24.04 LTS (x86_64) in us-east-1. If changing region, update this!"
  type        = string
  # Ubuntu 24.04 LTS in us-east-1 (check for updates or implement data source lookup)
  # For robustness, we will actually use a data source in main.tf, but keeping this as override
  default = ""
}

variable "vpc_id" {
  description = "VPC ID to deploy into. Leave empty to use default VPC"
  type        = string
  default     = ""
}
