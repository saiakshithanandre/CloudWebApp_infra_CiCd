#!/bin/bash
set -euxo pipefail

# Update
yum update -y

# Install & start Docker (Amazon Linux 2)
amazon-linux-extras install -y docker
systemctl enable --now docker

# Allow ec2-user to use docker (for manual SSH use later)
usermod -aG docker ec2-user || true

# Pull & run your app (NO trailing dot!)
docker pull akshithanandre/aws-terraform-docker-app:latest
docker rm -f springapp || true
docker run -d --restart=always --name springapp -p 8080:8080 akshithanandre/aws-terraform-docker-app:latest

# Basic health check log
#sleep 5
#docker ps || true
#curl -sS localhost:8080 || true
