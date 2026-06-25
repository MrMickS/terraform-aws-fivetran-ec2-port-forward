# Create an EC2 instance running Amazon Linux with port forwarding
# enabled

locals {
}

# AWS partition so the code is portable.
data "aws_partition" "current" {}

# Create base security group with no ingress rules but no outbound
# restrictions.
resource "aws_security_group" "fivetran_port_forward" {
  name        = "${var.name}-fivetran-port-forward"
  description = "Allow access to ${var.name} Gitlab Runner Pool"
  vpc_id      = var.vpc_id

  tags = merge({
    Name = "${var.name}-fivetran-port-forward"
    },
    var.tags
  )

  egress {
    from_port   = 0
    protocol    = "-1"
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Allow the RDS traffic
resource "aws_security_group_rule" "port_forwarding" {
  security_group_id = aws_security_group.fivetran_port_forward.id
  type              = "ingress"
  from_port         = var.rds_port
  protocol          = "tcp"
  to_port           = var.rds_port
  self              = true
}

# Define the instance policy and profile
resource "aws_iam_role_policy" "port_forwarding" {
  name = "${var.name}-port_forwarding"
  role = aws_iam_role.port_forwarding.id

  policy = <<EOT
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Action": [
        "ec2:*",
        "iam:PassRole"
     ],
      "Effect": "Allow",
      "Resource": "*"
    }
  ]
}
EOT
}

resource "aws_iam_role" "port_forwarding" {
  name = "${var.name}-port_forwarding"

  assume_role_policy = <<EOT
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Action": "sts:AssumeRole",
      "Principal": {
        "Service": "ec2.amazonaws.com"
      },
      "Effect": "Allow",
      "Sid": ""
    }
  ]
}
EOT

  tags = merge({
    Name = "${var.name}-port_forwarding"
    },
    var.tags
  )
}

# This will allow the server to be registered in AWS SSM to then be able to connect through SSM Session
resource "aws_iam_role_policy_attachment" "port_forwarding_ssm" {
  role       = aws_iam_role.port_forwarding.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "port_forwarding" {
  name = "${var.name}-port_forwarding"
  role = aws_iam_role.port_forwarding.name

  tags = var.tags
}

# Cloud-Init configuration so that the instance configures the port forwarding in each boot
data "cloudinit_config" "port_forwarding" {
  gzip          = true
  base64_encode = true

  part {
    filename     = "install_rds_port_forwarding.bash"
    content_type = "text/x-shellscript"
    content = templatefile("${path.module}/install_rds_port_forwarding.bash", {
      rds_port              = var.rds_port
      rds_instance_endpoint = var.rds_instance_endpoint
    })
  }
}

# Create the instance
resource "aws_instance" "this" {
  ami                  = var.ami
  instance_type        = var.instance_type
  iam_instance_profile = aws_iam_instance_profile.port_forwarding.name

  subnet_id        = var.subnet_id
  user_data_base64 = data.cloudinit_config.port_forwarding.rendered

  vpc_security_group_ids = [
    aws_security_group.fivetran_port_forward.id
  ]

  tags = merge({
    Name = var.name
    },
    var.tags
  )

  volume_tags = var.tags
}

# Elastic IP to attach to the instance to give a fixed IP address for
# Fivetran to connect to
resource "aws_eip" "port_forwarding" {
  domain   = "vpc"
  instance = aws_instance.this.id

  tags = merge({
    Name = var.name
    },
    var.tags
  )
}
