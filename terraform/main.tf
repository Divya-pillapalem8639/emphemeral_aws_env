terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Look up the latest Ubuntu 24.04 LTS AMI automatically so we do not hardcode a stale image ID
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}
resource "aws_security_group" "preview_sg" {
  name        = "ephemeral-preview-pr-${var.pr_id}-sg"
  description = "Allow HTTP access on port 8080 for temporary preview server"

  ingress {
    description = "Allow test traffic on port 8080"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Allow outbound traffic to install Docker and run app"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name        = "ephemeral-preview-pr-${var.pr_id}-sg"
    Project     = "ephemeral-aws-env"
    PR_ID       = var.pr_id
    Environment = var.app_env
  }
}

resource "aws_instance" "preview_server" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  vpc_security_group_ids = [aws_security_group.preview_sg.id]

  user_data = <<-EOF
              #!/bin/bash
              set -e
              apt-get update -y
              apt-get install -y docker.io
              systemctl start docker
              systemctl enable docker

              mkdir -p /opt/preview-app
              cat << 'PYEOF' > /opt/preview-app/server.py
              import os
              from http.server import BaseHTTPRequestHandler, HTTPServer

              PR_ID = os.getenv("PR_ID", "local")
              APP_ENV = os.getenv("APP_ENV", "dev")

              class Handler(BaseHTTPRequestHandler):
                  def do_GET(self):
                      if self.path == "/health":
                          self.send_response(200)
                          self.send_header("Content-Type", "application/json")
                          self.end_headers()
                          self.wfile.write(b'{"status":"ok"}')
                          return

                      self.send_response(200)
                      self.send_header("Content-Type", "text/html; charset=utf-8")
                      self.end_headers()
                      body = f"""
                      <html>
                        <body style="font-family: Arial, sans-serif; padding: 2rem;">
                          <h1>Ephemeral Preview Environment</h1>
                          <p><strong>PR ID:</strong> {PR_ID}</p>
                          <p><strong>Environment:</strong> {APP_ENV}</p>
                        </body>
                      </html>
                      """
                      self.wfile.write(body.encode("utf-8"))

              if __name__ == "__main__":
                  HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
              PYEOF

              cat << 'DFEOF' > /opt/preview-app/Dockerfile
              FROM python:3.12-slim
              WORKDIR /app
              RUN useradd -m appuser
              USER appuser
              COPY --chown=appuser:appuser server.py .
              EXPOSE 8080
              CMD ["python", "server.py"]
              DFEOF

              cd /opt/preview-app
              docker build -t preview-app:pr-${var.pr_id} .
              docker run -d --name preview-pr-${var.pr_id} \
                -p 8080:8080 \
                -e PR_ID="${var.pr_id}" \
                -e APP_ENV="${var.app_env}" \
                preview-app:pr-${var.pr_id}
              EOF

  tags = {
    Name        = "ephemeral-preview-pr-${var.pr_id}"
    Project     = "ephemeral-aws-env"
    PR_ID       = var.pr_id
    Environment = var.app_env
  }
}
