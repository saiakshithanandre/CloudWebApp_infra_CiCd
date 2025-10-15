variable "aws_region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "us-east-1"
}

variable "key_name" {
  description = "Existing EC2 key pair name (must exist in the region)"
  type        = string
  default     = "my-terraform-key"
}

variable "my_ip_cidr" {
  description = "Your IP in CIDR for SSH (e.g., 203.0.113.5/32). Use 0.0.0.0/0 only for demos."
  type        = string
  default     = "0.0.0.0/0"
}
variable "ami_id"      { default = "ami-05f663378ecac667d" } # your AMI
variable "app_port"    { default = 8080 }