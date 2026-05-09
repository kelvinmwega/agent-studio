---
name: terraform-aws
description: Automatically applies Terraform and AWS infrastructure best practices when writing .tf files, designing infrastructure, configuring CI/CD pipelines, or managing AWS resources. Triggers on Terraform module creation, AWS resource configuration, IAM policies, and infrastructure architecture decisions.
---

# Terraform & AWS Patterns

When working with Terraform and AWS infrastructure, automatically apply these patterns.

## Module Structure

```
infrastructure/
├── environments/
│   ├── dev.tfvars
│   ├── staging.tfvars
│   └── prod.tfvars
├── modules/
│   ├── networking/         # VPC, subnets, security groups
│   ├── database/           # RDS, Aurora, DynamoDB
│   ├── compute/            # ECS, EB, Lambda, App Runner
│   ├── dns/                # Route 53, ACM
│   ├── storage/            # S3, CloudFront
│   └── monitoring/         # CloudWatch, alarms, dashboards
├── main.tf                 # Module composition
├── variables.tf            # Input variables
├── outputs.tf              # Outputs
├── providers.tf            # Provider config
├── backend.tf              # S3 + DynamoDB state backend
└── terraform.tf            # Required providers + versions
```

- One module per concern — don't put VPC and RDS in the same module
- Modules should be reusable across environments via variables
- Pin provider versions: `required_providers { aws = { version = "~> 5.0" } }`

## Naming & Tagging

- Resource names: `${project}-${environment}-${resource}` (e.g., `fleet-log-prod-rds`)
- All resources must have tags:
  ```hcl
  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
    Owner       = "{{STUDIO_HANDLE}}"
  }
  ```
- Use `locals` for computed names — don't repeat concatenation

## State Management

- Remote state: S3 bucket + DynamoDB table for locking
- State bucket: versioning enabled, encryption enabled, public access blocked
- One state file per environment: `key = "${project}/${environment}/terraform.tfstate"`
- Never store secrets in state — use `sensitive = true` on outputs

## Security

- IAM: least privilege — never use `"Action": "*"` or `"Resource": "*"`
- Security groups: explicit ingress/egress rules, no `0.0.0.0/0` for non-public resources
- RDS: always in private subnet, no public access, encryption at rest enabled
- S3: block public access by default, enable versioning, server-side encryption
- Secrets: use AWS Secrets Manager or SSM Parameter Store — never tfvars for secrets
- Enable CloudTrail for audit logging

## Compute Patterns

### Elastic Beanstalk
- Single-container Docker platform
- Use `aws_elastic_beanstalk_configuration_template` for environment settings
- Health check path: `/api/health` (or custom)
- Auto-scaling: min=1, max=3 for dev; adjust for prod
- Use `.ebextensions/` for advanced config, `.platform/` for Buildfile/Procfile

### Lambda
- Use ARM architecture (`arm64`) for cost savings
- Set memory based on workload — don't use default 128MB for Node.js
- Timeout: set explicitly, never leave at default 3s for API handlers
- Layers for shared dependencies (but keep layers small)
- Use `@middy/core` middleware for common patterns (validation, error handling, CORS)

### App Runner
- Auto-scaling: min=1 for dev, configure based on load for prod
- Health check: TCP or HTTP, interval 10s, timeout 5s
- Use ECR (not source-based deployment) for production

## Database

- RDS: use `db.t4g.micro` for dev, right-size for prod
- Enable automated backups (retention 7 days minimum)
- Multi-AZ for production, single-AZ for dev
- Parameter groups: customise for your workload (e.g., `shared_buffers`, `max_connections`)
- Connection via private subnet — application connects through VPC

## CI/CD Integration

- `terraform validate` in CI (no AWS credentials needed)
- `terraform plan` on PR (with limited-scope IAM role)
- `terraform apply` on merge to main (with approval gate for prod)
- Store plan output as artifact — apply the exact plan that was reviewed

## Cost Control

- Use `t4g` instances (Graviton ARM) — 20% cheaper than x86
- Enable S3 lifecycle rules for old objects
- CloudFront: use price class 100 (cheapest) for dev
- Set billing alerts at threshold levels
- Tag everything — use Cost Explorer tag-based allocation
