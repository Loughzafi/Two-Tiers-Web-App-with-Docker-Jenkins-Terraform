# Terraform Infrastructure (Phase 5)

This folder contains a reusable Terraform foundation for Azure:
- Reusable modules under `infra/modules`
- Environment stacks under `infra/envs/dev` and `infra/envs/prod`
- Remote state with Azure Storage backend (supports state locking via blob lease)

## Provisioned Components

- Resource Group
- Azure Container Registry (ACR)
- Azure Key Vault
- Log Analytics Workspace
- Azure Container Apps Environment
- Azure Container App for the web tier
- Role assignments for least privilege (`AcrPull`, `Key Vault Secrets User`)

## Prerequisites

- Terraform >= 1.5
- Azure CLI logged in (`az login`)
- Existing state storage account/container for remote backend

## Environment Setup

1. Copy example variable files:
   - `infra/envs/dev/terraform.tfvars.example` -> `infra/envs/dev/terraform.tfvars`
   - `infra/envs/dev/backend.hcl.example` -> `infra/envs/dev/backend.hcl`
2. Fill in values (subscription, ACR name, image tag, DB endpoint, key vault secret IDs).

Repeat for prod with `infra/envs/prod`.

## Deploy Dev

```bash
cd infra/envs/dev
terraform init -backend-config=backend.hcl
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```

## Deploy Prod

```bash
cd infra/envs/prod
terraform init -backend-config=backend.hcl
terraform plan -var-file=terraform.tfvars
terraform apply -var-file=terraform.tfvars
```

## Backend Bootstrap (Optional)

Use script `infra/scripts/bootstrap-backend.ps1` to create remote state resources.

## Key Vault Secret Bootstrap

1. Create/update secrets in Key Vault (for example via Jenkins Phase 5 stage):
   - `db-password`
   - `mysql-root-password`
2. Get secret IDs for tfvars:
   - `infra/scripts/get-keyvault-secret-ids.ps1`

## Notes

- ACR pull is configured through managed identity by default (`acr_admin_enabled = false`).
- Container App runtime secrets are referenced from Key Vault, not stored inline in Terraform variables.
- Database tier infrastructure can be added next (Azure Database for MySQL Flexible Server).
