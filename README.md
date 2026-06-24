# 2-Tier Web App with Docker and Jenkins

A GitHub-ready DevOps portfolio project that demonstrates:
- A 2-tier application architecture (Node.js web app + MySQL database)
- Containerization with Docker and Docker Compose
- CI/CD automation with a Jenkins declarative pipeline

## Architecture

- Tier 1: Node.js + Express web application
- Tier 2: MySQL database
- CI/CD: Jenkins pipeline for install, test, Docker build, and smoke test

## Project Structure

```text
.
|-- app
|   |-- src
|   |   |-- app.js
|   |   |-- db.js
|   |   `-- server.js
|   |-- test
|   |   `-- health.test.js
|   |-- .dockerignore
|   |-- Dockerfile
|   `-- package.json
|-- db
|   `-- init.sql
|-- infra
|   |-- envs
|   |   |-- dev
|   |   `-- prod
|   |-- modules
|   `-- scripts
|-- jenkins
|   |-- docker-compose.jenkins.yml
|   `-- Dockerfile
|-- .env.example
|-- .gitignore
|-- docker-compose.yml
|-- Jenkinsfile
`-- README.md
```

## Prerequisites

- Docker Desktop (or Docker Engine + Compose plugin)
- Node.js 20+ (for local run outside Docker)
- Jenkins with Docker and Node.js available on the agent

## Quick Start (Local with Docker)

1. Optional: copy environment template
   - Windows PowerShell: `Copy-Item .env.example .env`
   - Linux/macOS: `cp .env.example .env`
2. Build and run:
   - `docker compose up -d --build`
3. Validate endpoints:
   - Health: `http://localhost:3000/health`
   - Root: `http://localhost:3000/`
   - Users: `http://localhost:3000/users`
4. Stop and clean:
   - `docker compose down -v`

## Run App Locally (No Docker)

1. Start database with Docker only:
   - `docker compose up -d db`
2. Install dependencies and run app:
   - `cd app`
   - `npm ci`
   - `npm run dev`

## Jenkins Pipeline

The pipeline is defined in `Jenkinsfile` and includes:
- Checkout
- Prepare immutable tags (`build-<BUILD_NUMBER>`, `sha-<GIT_SHA>`)
- Install dependencies (`npm ci`)
- Lint + test (`npm run lint`, `npm test`)
- Build Docker image
- Trivy image vulnerability scan (HIGH/CRITICAL fails the build)
- Start full stack with Docker Compose
- Smoke test on `/health`
- Registry login using Jenkins credentials
- Push image tags to registry
- Optional deployment to Azure Container Apps (`rolling` or `bluegreen`)
- Production manual approval gate before deployment
- Blue/green promotion approval to 100% traffic (prod)
- AIOps-style failure summary generation and chat notification (Slack/Teams)
- Cleanup containers/volumes in post step

## Suggested Jenkins Setup

- Create a Pipeline job using SCM (this GitHub repository)
- Ensure Jenkins agent has:
  - Docker CLI + Compose plugin
  - Node.js runtime
  - curl and timeout commands

## Local Jenkins + Trivy Environment (Windows)

This repository includes a Linux-compatible Jenkins stack so the existing `sh`-based pipeline can run with minimal changes.

1. Install Trivy on host:
   - `winget install --id AquaSecurity.Trivy -e --accept-package-agreements --accept-source-agreements`
2. Start Jenkins stack:
   - `docker compose -f jenkins/docker-compose.jenkins.yml up -d --build`
3. Get initial Jenkins admin password:
   - `docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword`
4. Open Jenkins:
   - `http://localhost:8080`

Reference docs: `jenkins/README.md`
- Create Jenkins Username/Password credential:
   - ID: `docker-registry-creds` (or update `DOCKER_CREDENTIALS_ID` parameter)
   - Username/password for Docker Hub or Azure Container Registry
- Configure Jenkins build parameters:
   - `REGISTRY_URL` examples: `docker.io`, `<your-acr-name>.azurecr.io`
   - `REGISTRY_REPOSITORY` examples: `<dockerhub-user>/two-tier-webapp`, `<acr-repo>/two-tier-webapp`

## Image Tag Strategy

- `build-<BUILD_NUMBER>`: traceability to Jenkins runs
- `sha-<GIT_SHA>`: immutable source-linked artifact

Example pushed images:
- `docker.io/your-user/two-tier-webapp:build-42`
- `docker.io/your-user/two-tier-webapp:sha-a1b2c3d4e5f6`

## Phase 3: Terraform on Azure

Terraform foundation is available under `infra/` with reusable modules and environment stacks (`dev` and `prod`).

Key capabilities:
- Reusable modules for Resource Group, ACR, Log Analytics, Container Apps Environment, and Web Container App
- Remote state backend support using Azure Storage (with state locking)
- Separate environment-level variables and backend configs

Quick start:
1. Read `infra/README.md`
2. Copy and fill:
   - `infra/envs/dev/terraform.tfvars.example` -> `infra/envs/dev/terraform.tfvars`
   - `infra/envs/dev/backend.hcl.example` -> `infra/envs/dev/backend.hcl`
3. Deploy dev:
   - `cd infra/envs/dev`
   - `terraform init -backend-config=backend.hcl`
   - `terraform plan -var-file=terraform.tfvars`
   - `terraform apply -var-file=terraform.tfvars`

## Phase 4: Deployment Strategy (Blue/Green or Rolling)

The Jenkins pipeline now supports deployment strategies to Azure Container Apps:
- `rolling`: route latest revision directly to 100% traffic
- `bluegreen`: route 10% to latest and keep 90% on previous revision, then promote to 100%

New Jenkins parameters:
- `DEPLOY_STRATEGY`: `none|rolling|bluegreen`
- `DEPLOY_ENVIRONMENT`: `dev|prod`
- `AZURE_SUBSCRIPTION_ID`, `AZURE_RESOURCE_GROUP`, `AZURE_CONTAINER_APP_NAME`
- `AZURE_CLIENT_ID_CREDENTIAL_ID`
- `AZURE_CLIENT_SECRET_CREDENTIAL_ID`
- `AZURE_TENANT_ID_CREDENTIAL_ID`

Required Jenkins credentials (Secret Text):
- `azure-sp-client-id`
- `azure-sp-client-secret`
- `azure-sp-tenant-id`

Terraform support for this strategy is enabled with `web_revision_mode = "Multiple"` in dev/prod environment variables.

## Phase 5: Security and Governance

Phase 5 adds production-grade secret management and least-privilege access:
- Runtime secrets moved to Azure Key Vault references
- Container App uses managed identity for ACR pull and Key Vault secret reads
- Terraform creates role assignments:
   - `AcrPull` on ACR scope
   - `Key Vault Secrets User` on Key Vault scope

New Jenkins parameters:
- `AZURE_KEY_VAULT_NAME`
- `DB_PASSWORD_CREDENTIAL_ID`
- `MYSQL_ROOT_PASSWORD_CREDENTIAL_ID`

New Jenkins credential expectations:
- Secret Text: `db-password`
- Secret Text: `mysql-root-password`

Pipeline behavior:
1. Sync Jenkins secrets into Key Vault before deployment
2. Deploy/update Container App revision
3. Route traffic based on deployment strategy

Terraform changes for envs:
- `acr_admin_enabled` defaults to `false`
- `key_vault_name`
- `key_vault_secret_ids` map with Key Vault secret IDs

## Phase 6: AIOps Failure Intelligence and ChatOps

Phase 6 adds automated build failure summarization with webhook delivery:
- Extracts high-signal failure lines from Jenkins logs
- Archives a machine-readable artifact (`failure-summary.txt`)
- Sends summary to Slack or Teams webhook

New Jenkins parameters:
- `NOTIFICATION_CHANNEL`: `none|slack|teams`
- `NOTIFICATION_WEBHOOK_CREDENTIAL_ID`
- `ENABLE_FAILURE_SUMMARY`

Expected Jenkins credentials:
- Secret Text: `chatops-webhook` (or your own ID passed in `NOTIFICATION_WEBHOOK_CREDENTIAL_ID`)

Typical usage:
1. Set `NOTIFICATION_CHANNEL=slack` (or `teams`)
2. Set `NOTIFICATION_WEBHOOK_CREDENTIAL_ID` to a valid Secret Text credential ID
3. Keep `ENABLE_FAILURE_SUMMARY=true`

## Resume Bullet Ideas

- Built and automated a 2-tier containerized web platform using Docker and Jenkins CI/CD.
- Implemented automated test/build/smoke-test pipeline with deployment validation gates.
- Standardized local and CI environments with Docker Compose for reproducible delivery.

## Future Improvements

- Push versioned images to Docker Hub or GHCR
- Add Terraform to provision Jenkins host and runtime infra
- Add reverse proxy (Nginx) and TLS termination
- Add monitoring stack (Prometheus + Grafana)
