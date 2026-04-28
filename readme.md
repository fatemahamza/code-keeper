# code-keeper

A complete CI/CD pipeline system for a microservices application, built using GitLab, Terraform, and Ansible on AWS. This project automates the full software delivery lifecycle — from infrastructure provisioning to application deployment across staging and production environments.

## Overview

code-keeper deploys three microservices:

- **inventory** — RESTful API for managing a movie inventory (Python/Flask + PostgreSQL)
- **billing** — Billing event processor (Python + PostgreSQL + RabbitMQ)
- **api-gateway** — Routes requests to microservices (Python/Flask + RabbitMQ)

## Tech Stack

| Category | Tools |
|----------|-------|
| CI/CD | GitLab (self-hosted), GitLab Runner |
| Infrastructure as Code | Terraform |
| Configuration Management | Ansible |
| Cloud | AWS (EC2, RDS, VPC, S3, DynamoDB, CloudWatch, Cognito, IAM) |
| Containerization | Docker, DockerHub |
| Databases | PostgreSQL |
| Messaging | RabbitMQ |

## Repositories

| Repository | Description |
|------------|-------------|
| `infrastructure` | Terraform infrastructure code + Ansible playbooks + 6-stage pipeline |
| `inventory` | Inventory microservice + CI/CD pipeline |
| `billing` | Billing microservice + CI/CD pipeline |
| `api-gateway` | API Gateway microservice + CI/CD pipeline |

## Infrastructure Pipeline

```
Init → Validate → Plan → Apply Staging → Approval → Apply Production
```

Terraform state is stored remotely in S3 with DynamoDB locking to prevent conflicts.

## Application Pipelines

```
Build → Test → Scan → Containerize → Deploy Staging → Approval → Deploy Production
```

| Stage | Description |
|-------|-------------|
| Build | Builds Docker image and pushes to DockerHub |
| Test | Runs a smoke test to verify the app loads |
| Scan | Scans Docker image for vulnerabilities using Grype |
| Containerize | Tags image as `latest` and pushes to DockerHub |
| Deploy Staging | Deploys containers to staging EC2 via SSH |
| Approval | Manual gate before production |
| Deploy Production | Deploys containers to production EC2 via SSH |

## Setup

### 1. Provision GitLab and Runner with Ansible

```bash
cd ansible
ansible-playbook gitlab-playbook.yml
ansible-playbook runner-playbook.yml
```

### 2. Provision Infrastructure

Push to the `main` branch of the `infrastructure` repo to trigger the pipeline.

### 3. Configure CI/CD Variables

Add the following variables to each app repo under GitLab → Settings → CI/CD → Variables:

| Variable | Description |
|----------|-------------|
| `STAGING_IP` | Staging EC2 public IP |
| `PRODUCTION_IP` | Production EC2 public IP |
| `SSH_PRIVATE_KEY` | Private key for EC2 SSH access |
| `DOCKER_USERNAME` | DockerHub username |
| `DOCKER_PASSWORD` | DockerHub password |

### 4. Deploy Applications

Push to the `main` branch of any app repo to trigger its pipeline.

## Verify Deployments

```bash
# Check all containers are running
ssh -i ~/.ssh/CD_key.pem ec2-user@<EC2_IP> "docker ps"

# Test inventory
curl http://<EC2_IP>:8080/api/movies

# Test api-gateway
curl http://<EC2_IP>:3000/api/movies
```

## Security

- All credentials stored as GitLab CI/CD variables — never in code
- Pipelines trigger only on protected `main` branch
- GitLab Runner uses IAM role with least privilege
- Docker images scanned for vulnerabilities on every pipeline run
- EC2 access via SSH key only
- GitLab public signups disabled