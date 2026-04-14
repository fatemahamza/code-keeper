provider "aws" {
  region = "us-east-1"
}

resource "aws_security_group" "gitlab_sg" {
  name        = "gitlab-sg"
  description = "Security group for GitLab server"

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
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

resource "aws_instance" "gitlab_server" {
  ami                    = "ami-0c7217cdde317cfec"  # Ubuntu 22.04 us-east-1
  instance_type          = "t3.small"
  key_name               = "CD_key"
  subnet_id              = "subnet-0fd1428dd6b696575"
  vpc_security_group_ids = [aws_security_group.gitlab_sg.id]

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
  }

  tags = {
    Name = "gitlab-server"
  }

  user_data = <<-EOF
  #!/bin/bash
  fallocate -l 4G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
EOF
}

resource "aws_instance" "gitlab_runner" {
  ami                    = "ami-0c7217cdde317cfec"
  instance_type          = "t3.small"
  key_name               = "CD_key"
  subnet_id              = "subnet-0fd1428dd6b696575"
  vpc_security_group_ids = [aws_security_group.gitlab_sg.id]
  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }
  tags = {
    Name = "gitlab-runner"
  }
}

output "gitlab_public_ip" {
  value = aws_instance.gitlab_server.public_ip
}

output "runner_public_ip" {
  value = aws_instance.gitlab_runner.public_ip
}

output "gitlab_instance_id" {
  value = aws_instance.gitlab_server.id
}

output "runner_instance_id" {
  value = aws_instance.gitlab_runner.id
}