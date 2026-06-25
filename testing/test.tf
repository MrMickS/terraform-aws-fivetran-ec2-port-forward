# Test the Fivetran EC2 port forwarding module

variable "aws_region" {}
variable "name" {}
variable "rds_port" {}
variable "vpc_id" {}
variable "subnet_id" {}
variable "ami" {}

module "test" {
  source = "../"

  name                  = var.name
  rds_port              = var.rds_port
  rds_instance_endpoint = aws_instance.target.private_dns
  vpc_id                = var.vpc_id
  subnet_id             = var.subnet_id
  ami                   = var.ami
}

# Create an EC2 instance to provide a DNS for the RDS endpoint.
# Use a free-tier instance type to ensure that there are no costs
resource "aws_instance" "target" {
  ami           = var.ami
  instance_type = "t3.micro"
  subnet_id     = var.subnet_id

  tags = {
    Name = "port_forwarding_target"
  }
}
