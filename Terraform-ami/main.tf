# provider "aws" {
#   region  = "us-east-1"
#   profile = "aks"
# }
#
# resource "aws_security_group" "app_sg" {
#   name        = "app-security-group"
#   description = "Allow inbound traffic for web application"
#
#   ingress {
#     from_port   = 22
#     to_port     = 22
#     protocol    = "tcp"
#     cidr_blocks = [var.my_ip_cidr]
#   }
#
#   ingress {
#     from_port   = 8080
#     to_port     = 8080
#     protocol    = "tcp"
#     cidr_blocks = ["0.0.0.0/0"]
#   }
#
#   egress {
#     from_port   = 0
#     to_port     = 0
#     protocol    = "-1"
#     cidr_blocks = ["0.0.0.0/0"]
#   }
# }
#
# resource "aws_instance" "spring_app" {
#   ami                    = "ami-05f663378ecac667d"  # replace with Packer AMI ID
#   instance_type          = "t2.micro"
#   key_name               = var.key_name
#   vpc_security_group_ids = [aws_security_group.app_sg.id]
#   associate_public_ip_address = true
#
#   tags = {
#     Name = "spring-app-ec2"
#   }
# }
#
# output "app_public_ip" {
#   value = aws_instance.spring_app.public_ip
# }
#
# output "app_url" {
#   value = "http://${aws_instance.spring_app.public_ip}:8080"
# }
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.60.0"
    }
  }
}


provider "aws" {
  region  = "us-east-1"
  profile = "aks"
}



# ---------- Default VPC & Subnets ----------
data "aws_vpc" "default" { default = true }

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

# ---------- Security Groups ----------
# ALB SG: public HTTP
resource "aws_security_group" "alb_sg" {
  name        = "alb-sg"
  description = "ALB ingress"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# App SG: 22 from your IP; 8080 from ALB only
resource "aws_security_group" "app_sg" {
  name        = "app-sg"
  description = "Allow SSH from my IP; app from ALB only"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
    description = "SSH from my IP"
  }

  ingress {
    from_port       = var.app_port
    to_port         = var.app_port
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id] # only ALB can hit 8080
    description     = "App from ALB"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

}

# ---------- Load Balancer + Target Group ----------
resource "aws_lb" "alb" {
  name               = "demo-alb"
  load_balancer_type = "application"
  subnets            = data.aws_subnets.default.ids
  security_groups    = [aws_security_group.alb_sg.id]
}

resource "aws_lb_target_group" "app_tg" {
  name        = "app-tg-8080"
  port        = var.app_port            # 8080
  protocol    = "HTTP"
  vpc_id      = data.aws_vpc.default.id
  deregistration_delay = 30

  health_check {
    protocol            = "HTTP"
    path                = "/hello"      # your app endpoint
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 3
    unhealthy_threshold = 2
  }

  lifecycle { create_before_destroy = true }
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn
  }
}

# ---------- Launch Template + ASG ----------
resource "aws_launch_template" "app" {
  name_prefix               = "spring-app-"
  image_id                  = var.ami_id
  instance_type             = "t2.micro"
  key_name                  = var.key_name
  vpc_security_group_ids    = [aws_security_group.app_sg.id]

  # Optional: if your AMI doesn't auto-start the app, add user_data to run it.
  # user_data = base64encode(file("${path.module}/userdata.sh"))
}

resource "aws_autoscaling_group" "app" {
  name                      = "spring-app-asg"
  min_size                  = 1
  desired_capacity          = 2
  max_size                  = 3
  vpc_zone_identifier       = data.aws_subnets.default.ids
  health_check_type         = "ELB"
  health_check_grace_period = 90

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  target_group_arns = [aws_lb_target_group.app_tg.arn]
}

# ---------- Helpful outputs ----------
output "alb_dns_name" {
  value = aws_lb.alb.dns_name
}

output "test_url" {
  value = "http://${aws_lb.alb.dns_name}/hello"
}
