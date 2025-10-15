#
# # latest Amazon Linux 2 AMI
# data "aws_ami" "amazon_linux" {
#   most_recent = true
#   owners      = ["amazon"]
#   filter {
#     name   = "name"
#     values = ["amzn2-ami-hvm-*-x86_64-gp2"]
#   }
# }
#
# # --- Infrastructure Resources ---
# # Security Group to allow web traffic
# resource "aws_security_group" "app_sg" {
#   name        = "app-security-group"
#   description = "Allow inbound traffic for web application"
#
#   # Inbound rules for SSH and application port
#   ingress {
#     from_port   = 22
#     to_port     = 22
#     protocol    = "tcp"
#     cidr_blocks = ["0.0.0.0/0"] # WARNING: Open for demonstration, restrict in production
#   }
#
#   ingress {
#     from_port   = 8080
#     to_port     = 8080
#     protocol    = "tcp"
#     cidr_blocks = ["0.0.0.0/0"] # WARNING: Open for demonstration, restrict in production
#   }
#
#   # Allow all outbound traffic
#   egress {
#     from_port   = 0
#     to_port     = 0
#     protocol    = "-1"
#     cidr_blocks = ["0.0.0.0/0"]
#   }
# }
#
# # EC2 Instance with User Data script
# resource "aws_instance" "spring_app" {
#   ami           = data.aws_ami.amazon_linux.id
#   instance_type = "t2.micro"
#   key_name      = "my-terraform-key"
#   vpc_security_group_ids = [aws_security_group.app_sg.id]
#   user_data              = file("user_data.sh")
#
#   tags = {
#     Name = "spring-app-ec2"
#   }
# }
#
# # --- Output the Public IP ---
# output "app_public_ip" {
#   value = aws_instance.spring_app.public_ip
# }


terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# provider "aws" {
#   region = var.aws_region
# }

# Latest Amazon Linux 2 AMI (x86_64)
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

# Security Group
resource "aws_security_group" "app_sg" {
  name        = "app-security-group"
  description = "Allow inbound traffic for web application"

  # SSH (ideally restrict to your IP)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr] # change default in variables.tf to your /32 when ready
  }

  # App port
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # All egress
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# EC2 Instance
resource "aws_instance" "spring_app" {
  ami                                  = data.aws_ami.amazon_linux.id
  instance_type                        = "t2.micro"
  key_name                             = var.key_name
  vpc_security_group_ids               = [aws_security_group.app_sg.id]
  associate_public_ip_address          = true
  user_data                            = file("user_data.sh")
  user_data_replace_on_change          = true  # ensures re-run if script changes
  metadata_options {
    http_tokens = "required"
  }

  tags = {
    Name = "spring-app-ec2"
  }
}

# Outputs
output "app_public_ip" {
  value = aws_instance.spring_app.public_ip
}

output "app_url" {
  value = "http://${aws_instance.spring_app.public_ip}:8080"
}
