# Terraform Rules

These rules apply when working on Terraform infrastructure code. Stack: AWS, Terraform, GitHub Actions CI/CD, S3 + DynamoDB remote state.

---

## Naming conventions

- All resource names in `snake_case`: `aws_s3_bucket.static_assets`, not `staticAssets` or `StaticAssets`
- Resource names describe the resource, not the provider: `main_vpc`, not `aws_vpc_main`
- Variable names in `snake_case`; locals in `snake_case`
- Module source references use the `//` path syntax:
  ```hcl
  module "dns" {
    source = "../../modules/dns"
  }
  ```

## Variables

- Every variable must have:
  - `description` — explain what it is and where it comes from
  - `type` — explicit type constraint (no untyped `variable "foo" {}`)
  - `default` only if the value is genuinely optional
- Sensitive variables use `sensitive = true`:
  ```hcl
  variable "db_password" {
    type      = string
    sensitive = true
  }
  ```
- Group related variables in separate `variables.tf` files per module

## Outputs

- Sensitive outputs must have `sensitive = true`
- All outputs have a `description`
- Don't output secrets to parent modules unless strictly required

## State

- Remote state stored in S3 with DynamoDB locking:
  ```hcl
  terraform {
    backend "s3" {
      bucket         = "your-terraform-state"
      key            = "project/env/terraform.tfstate"
      region         = var.aws_region
      dynamodb_table = "terraform-lock"
      encrypt        = true
    }
  }
  ```
- Never commit `terraform.tfstate` or `*.tfstate.backup` to version control
- Add to `.gitignore`: `*.tfstate`, `*.tfstate.*`, `.terraform/`

## Environments

- Use Terraform workspaces for environment separation (`dev`, `staging`, `prod`)
- Environment-specific values in `terraform.tfvars` (gitignored) or via CI environment variables
- No hardcoded environment names in resource names — use `var.environment` or `terraform.workspace`

## AWS resources

- Tag **all** AWS resources with at minimum:
  ```hcl
  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
  ```
- Use a `locals.tf` with a `common_tags` local and merge it: `tags = merge(local.common_tags, { ... })`
- No hardcoded AWS region — always use `var.aws_region`
- No hardcoded account IDs — use `data "aws_caller_identity" "current" {}`

## Code style

- Run `terraform fmt` before every commit — enforced by pre-commit hook and CI
- Run `terraform validate` in CI (no AWS credentials required)
- `terraform plan` output reviewed before `apply` — never apply blindly
- Use `moved` blocks when renaming resources instead of destroy + recreate

## Module structure

```
infrastructure/
  modules/
    dns/          ← reusable module
    networking/
    compute/
  environments/
    dev/
    staging/
    prod/
  main.tf
  variables.tf
  outputs.tf
  providers.tf
```

- Reusable modules live in `modules/` — parameterised, no environment-specific defaults
- Environment roots in `environments/` call modules with environment-specific values
- `providers.tf` defines the required providers and versions — pin to `~>` minor version

## Security

- No credentials or secrets in `.tf` files — use `var` with `sensitive = true` and inject via CI
- Enable encryption on all S3 buckets, RDS instances, and EBS volumes
- Use IAM least-privilege — no `"*"` actions in production policies without justification comment
- Enable CloudTrail and VPC Flow Logs in production environments
