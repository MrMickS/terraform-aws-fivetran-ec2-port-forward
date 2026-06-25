variable "name" {
  type        = string
  description = "Name of the port forwarder."
}

variable "rds_instance_endpoint" {
  type        = string
  description = "RDS Instance endpoint"
}

variable "rds_port" {
  type        = number
  description = "RDS service port."
}

variable "vpc_id" {
  type        = string
  description = "VPC to create the instance in."
}

variable "subnet_id" {
  type        = string
  description = "Subnet to create the instance in."
}

variable "instance_type" {
  type        = string
  description = <<EOF
(Optional) AWS Instance type. Defaults to `t3.micro` (Free Tier)."
EOF
  default     = "t3.micro"
}

variable "ami" {
  type        = string
  description = "AMI to use for the instance."
}

variable "tags" {
  type        = map(any)
  description = <<EOF
(Optional) Map of tags to apply to all resources. Defaults to `{}`.
EOF
  default     = {}
}

