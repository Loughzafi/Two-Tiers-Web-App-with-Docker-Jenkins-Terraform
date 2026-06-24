pipeline {
  agent any

  options {
    timestamps()
  }

  parameters {
    string(name: 'REGISTRY_URL', defaultValue: 'docker.io', description: 'Container registry host (e.g. docker.io, myregistry.azurecr.io)')
    string(name: 'REGISTRY_REPOSITORY', defaultValue: 'your-dockerhub-user/two-tier-webapp', description: 'Registry repository path (e.g. team/app)')
    string(name: 'DOCKER_CREDENTIALS_ID', defaultValue: 'docker-registry-creds', description: 'Jenkins username/password credentials ID for registry login')
    choice(name: 'DEPLOY_STRATEGY', choices: ['none', 'rolling', 'bluegreen'], description: 'Deployment strategy after push.')
    choice(name: 'DEPLOY_ENVIRONMENT', choices: ['dev', 'prod'], description: 'Target environment for deployment.')
    string(name: 'AZURE_SUBSCRIPTION_ID', defaultValue: '', description: 'Azure subscription ID for deployment (required when DEPLOY_STRATEGY != none).')
    string(name: 'AZURE_RESOURCE_GROUP', defaultValue: '', description: 'Azure resource group containing the Container App.')
    string(name: 'AZURE_CONTAINER_APP_NAME', defaultValue: '', description: 'Azure Container App name for deployment.')
    string(name: 'AZURE_KEY_VAULT_NAME', defaultValue: '', description: 'Azure Key Vault name for runtime secret sync.')
    string(name: 'AZURE_CLIENT_ID_CREDENTIAL_ID', defaultValue: 'azure-sp-client-id', description: 'Jenkins Secret Text credential ID for Azure service principal client ID.')
    string(name: 'AZURE_CLIENT_SECRET_CREDENTIAL_ID', defaultValue: 'azure-sp-client-secret', description: 'Jenkins Secret Text credential ID for Azure service principal client secret.')
    string(name: 'AZURE_TENANT_ID_CREDENTIAL_ID', defaultValue: 'azure-sp-tenant-id', description: 'Jenkins Secret Text credential ID for Azure tenant ID.')
    string(name: 'DB_PASSWORD_CREDENTIAL_ID', defaultValue: 'db-password', description: 'Jenkins Secret Text credential ID for DB password.')
    string(name: 'MYSQL_ROOT_PASSWORD_CREDENTIAL_ID', defaultValue: 'mysql-root-password', description: 'Jenkins Secret Text credential ID for MySQL root password.')
    choice(name: 'NOTIFICATION_CHANNEL', choices: ['none', 'slack', 'teams'], description: 'Post deployment/build notifications channel.')
    string(name: 'NOTIFICATION_WEBHOOK_CREDENTIAL_ID', defaultValue: 'chatops-webhook', description: 'Jenkins Secret Text credential ID for Slack/Teams webhook URL.')
    booleanParam(name: 'ENABLE_FAILURE_SUMMARY', defaultValue: true, description: 'Generate and send concise failure summaries for failed builds.')
  }

  environment {
    IMAGE_NAME = "two-tier-webapp"
    IMAGE_TAG = "${env.BUILD_NUMBER}"
    FULL_IMAGE = "${IMAGE_NAME}:${IMAGE_TAG}"
    SHORT_SHA = ""
    REGISTRY_BUILD_IMAGE = ""
    REGISTRY_SHA_IMAGE = ""
    AZURE_CLI_IMAGE = "mcr.microsoft.com/azure-cli:2.74.0"
    LATEST_REVISION = ""
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
      }
    }

    stage('Prepare Image Tags') {
      steps {
        script {
          env.SHORT_SHA = sh(script: 'git rev-parse --short=12 HEAD', returnStdout: true).trim()
          env.REGISTRY_BUILD_IMAGE = "${params.REGISTRY_URL}/${params.REGISTRY_REPOSITORY}:build-${env.BUILD_NUMBER}"
          env.REGISTRY_SHA_IMAGE = "${params.REGISTRY_URL}/${params.REGISTRY_REPOSITORY}:sha-${env.SHORT_SHA}"
        }
      }
    }

    stage('Install Dependencies') {
      steps {
        sh 'cd app && npm ci'
      }
    }

    stage('Lint and Unit Test') {
      steps {
        sh 'cd app && npm run lint'
        sh 'cd app && npm test'
      }
    }

    stage('Build Docker Image') {
      steps {
        sh 'docker build -t ${FULL_IMAGE} ./app'
        sh 'docker tag ${FULL_IMAGE} ${REGISTRY_BUILD_IMAGE}'
        sh 'docker tag ${FULL_IMAGE} ${REGISTRY_SHA_IMAGE}'
      }
    }

    stage('Security Scan (Trivy)') {
      steps {
        sh '''
          docker run --rm \
            -v /var/run/docker.sock:/var/run/docker.sock \
            aquasec/trivy:0.54.1 image \
            --severity HIGH,CRITICAL \
            --exit-code 1 \
            --no-progress \
            ${FULL_IMAGE}
        '''
      }
    }

    stage('Compose Smoke Test') {
      steps {
        sh '''
          docker compose down -v || true
          docker compose up -d --build

          timeout 90 sh -c 'until curl -sf http://localhost:3000/health; do sleep 2; done'
          docker compose ps
        '''
      }
    }

    stage('Registry Login') {
      steps {
        withCredentials([usernamePassword(credentialsId: "${params.DOCKER_CREDENTIALS_ID}", usernameVariable: 'REGISTRY_USERNAME', passwordVariable: 'REGISTRY_PASSWORD')]) {
          sh '''
            echo "${REGISTRY_PASSWORD}" | docker login ${REGISTRY_URL} -u "${REGISTRY_USERNAME}" --password-stdin
          '''
        }
      }
    }

    stage('Push Image Tags') {
      steps {
        sh 'docker push ${REGISTRY_BUILD_IMAGE}'
        sh 'docker push ${REGISTRY_SHA_IMAGE}'
      }
    }

    stage('Production Approval Gate') {
      when {
        expression {
          return params.DEPLOY_STRATEGY != 'none' && params.DEPLOY_ENVIRONMENT == 'prod'
        }
      }
      steps {
        timeout(time: 30, unit: 'MINUTES') {
          input message: 'Approve production deployment?', ok: 'Deploy'
        }
      }
    }

    stage('Sync Runtime Secrets to Key Vault') {
      when {
        expression {
          return params.DEPLOY_STRATEGY != 'none' && params.AZURE_KEY_VAULT_NAME?.trim()
        }
      }
      steps {
        withCredentials([
          string(credentialsId: "${params.AZURE_CLIENT_ID_CREDENTIAL_ID}", variable: 'AZURE_CLIENT_ID'),
          string(credentialsId: "${params.AZURE_CLIENT_SECRET_CREDENTIAL_ID}", variable: 'AZURE_CLIENT_SECRET'),
          string(credentialsId: "${params.AZURE_TENANT_ID_CREDENTIAL_ID}", variable: 'AZURE_TENANT_ID'),
          string(credentialsId: "${params.DB_PASSWORD_CREDENTIAL_ID}", variable: 'DB_PASSWORD'),
          string(credentialsId: "${params.MYSQL_ROOT_PASSWORD_CREDENTIAL_ID}", variable: 'MYSQL_ROOT_PASSWORD')
        ]) {
          sh '''
            set -euo pipefail

            test -n "${AZURE_SUBSCRIPTION_ID}"
            test -n "${AZURE_KEY_VAULT_NAME}"

            docker run --rm \
              -e AZURE_CLIENT_ID \
              -e AZURE_CLIENT_SECRET \
              -e AZURE_TENANT_ID \
              -e AZURE_SUBSCRIPTION_ID \
              -e AZURE_KEY_VAULT_NAME \
              -e DB_PASSWORD \
              -e MYSQL_ROOT_PASSWORD \
              ${AZURE_CLI_IMAGE} \
              /bin/bash -lc '
                set -euo pipefail
                az login --service-principal -u "$AZURE_CLIENT_ID" -p "$AZURE_CLIENT_SECRET" --tenant "$AZURE_TENANT_ID" >/dev/null
                az account set --subscription "$AZURE_SUBSCRIPTION_ID"

                az keyvault secret set --vault-name "$AZURE_KEY_VAULT_NAME" --name "db-password" --value "$DB_PASSWORD" >/dev/null
                az keyvault secret set --vault-name "$AZURE_KEY_VAULT_NAME" --name "mysql-root-password" --value "$MYSQL_ROOT_PASSWORD" >/dev/null
              '
          '''
        }
      }
    }

    stage('Deploy Candidate Revision') {
      when {
        expression {
          return params.DEPLOY_STRATEGY != 'none'
        }
      }
      steps {
        withCredentials([
          string(credentialsId: "${params.AZURE_CLIENT_ID_CREDENTIAL_ID}", variable: 'AZURE_CLIENT_ID'),
          string(credentialsId: "${params.AZURE_CLIENT_SECRET_CREDENTIAL_ID}", variable: 'AZURE_CLIENT_SECRET'),
          string(credentialsId: "${params.AZURE_TENANT_ID_CREDENTIAL_ID}", variable: 'AZURE_TENANT_ID')
        ]) {
          sh '''
            set -euo pipefail

            test -n "${AZURE_SUBSCRIPTION_ID}"
            test -n "${AZURE_RESOURCE_GROUP}"
            test -n "${AZURE_CONTAINER_APP_NAME}"

            docker run --rm \
              -e AZURE_CLIENT_ID \
              -e AZURE_CLIENT_SECRET \
              -e AZURE_TENANT_ID \
              -e AZURE_SUBSCRIPTION_ID \
              -e AZURE_RESOURCE_GROUP \
              -e AZURE_CONTAINER_APP_NAME \
              -e REGISTRY_SHA_IMAGE \
              -e BUILD_NUMBER \
              ${AZURE_CLI_IMAGE} \
              /bin/bash -lc '
                set -euo pipefail
                az login --service-principal -u "$AZURE_CLIENT_ID" -p "$AZURE_CLIENT_SECRET" --tenant "$AZURE_TENANT_ID" >/dev/null
                az account set --subscription "$AZURE_SUBSCRIPTION_ID"
                az containerapp update \
                  --resource-group "$AZURE_RESOURCE_GROUP" \
                  --name "$AZURE_CONTAINER_APP_NAME" \
                  --image "$REGISTRY_SHA_IMAGE" \
                  --revision-suffix "b${BUILD_NUMBER}" >/dev/null
                az containerapp revision list \
                  --resource-group "$AZURE_RESOURCE_GROUP" \
                  --name "$AZURE_CONTAINER_APP_NAME" \
                  --query "sort_by([?properties.active], &properties.createdTime)[-1].name" \
                  -o tsv
              ' > .latest_revision
          '''

          script {
            env.LATEST_REVISION = sh(script: 'cat .latest_revision | tr -d "\\r\\n"', returnStdout: true).trim()
          }
        }
      }
    }

    stage('Route Traffic (Canary or Rolling)') {
      when {
        expression {
          return params.DEPLOY_STRATEGY != 'none'
        }
      }
      steps {
        withCredentials([
          string(credentialsId: "${params.AZURE_CLIENT_ID_CREDENTIAL_ID}", variable: 'AZURE_CLIENT_ID'),
          string(credentialsId: "${params.AZURE_CLIENT_SECRET_CREDENTIAL_ID}", variable: 'AZURE_CLIENT_SECRET'),
          string(credentialsId: "${params.AZURE_TENANT_ID_CREDENTIAL_ID}", variable: 'AZURE_TENANT_ID')
        ]) {
          sh '''
            set -euo pipefail

            docker run --rm \
              -e AZURE_CLIENT_ID \
              -e AZURE_CLIENT_SECRET \
              -e AZURE_TENANT_ID \
              -e AZURE_SUBSCRIPTION_ID \
              -e AZURE_RESOURCE_GROUP \
              -e AZURE_CONTAINER_APP_NAME \
              -e DEPLOY_STRATEGY \
              -e LATEST_REVISION \
              ${AZURE_CLI_IMAGE} \
              /bin/bash -lc '
                set -euo pipefail
                az login --service-principal -u "$AZURE_CLIENT_ID" -p "$AZURE_CLIENT_SECRET" --tenant "$AZURE_TENANT_ID" >/dev/null
                az account set --subscription "$AZURE_SUBSCRIPTION_ID"

                ACTIVE_REVISIONS=$(az containerapp revision list \
                  --resource-group "$AZURE_RESOURCE_GROUP" \
                  --name "$AZURE_CONTAINER_APP_NAME" \
                  --query "sort_by([?properties.active], &properties.createdTime)[].name" \
                  -o tsv)

                PREVIOUS_REVISION=""
                for revision in $ACTIVE_REVISIONS; do
                  if [ "$revision" != "$LATEST_REVISION" ]; then
                    PREVIOUS_REVISION="$revision"
                  fi
                done

                if [ "$DEPLOY_STRATEGY" = "bluegreen" ] && [ -n "$PREVIOUS_REVISION" ] && [ "$PREVIOUS_REVISION" != "null" ]; then
                  az containerapp ingress traffic set \
                    --resource-group "$AZURE_RESOURCE_GROUP" \
                    --name "$AZURE_CONTAINER_APP_NAME" \
                    --revision-weight "$PREVIOUS_REVISION=90" "$LATEST_REVISION=10" >/dev/null
                else
                  az containerapp ingress traffic set \
                    --resource-group "$AZURE_RESOURCE_GROUP" \
                    --name "$AZURE_CONTAINER_APP_NAME" \
                    --revision-weight "$LATEST_REVISION=100" >/dev/null
                fi
              '
          '''
        }
      }
    }

    stage('Post-Deploy Health Check') {
      when {
        expression {
          return params.DEPLOY_STRATEGY != 'none'
        }
      }
      steps {
        withCredentials([
          string(credentialsId: "${params.AZURE_CLIENT_ID_CREDENTIAL_ID}", variable: 'AZURE_CLIENT_ID'),
          string(credentialsId: "${params.AZURE_CLIENT_SECRET_CREDENTIAL_ID}", variable: 'AZURE_CLIENT_SECRET'),
          string(credentialsId: "${params.AZURE_TENANT_ID_CREDENTIAL_ID}", variable: 'AZURE_TENANT_ID')
        ]) {
          sh '''
            set -euo pipefail

            docker run --rm \
              -e AZURE_CLIENT_ID \
              -e AZURE_CLIENT_SECRET \
              -e AZURE_TENANT_ID \
              -e AZURE_SUBSCRIPTION_ID \
              -e AZURE_RESOURCE_GROUP \
              -e AZURE_CONTAINER_APP_NAME \
              -e LATEST_REVISION \
              ${AZURE_CLI_IMAGE} \
              /bin/bash -lc '
                set -euo pipefail
                az login --service-principal -u "$AZURE_CLIENT_ID" -p "$AZURE_CLIENT_SECRET" --tenant "$AZURE_TENANT_ID" >/dev/null
                az account set --subscription "$AZURE_SUBSCRIPTION_ID"

                REVISION_FQDN=$(az containerapp revision show \
                  --resource-group "$AZURE_RESOURCE_GROUP" \
                  --name "$AZURE_CONTAINER_APP_NAME" \
                  --revision "$LATEST_REVISION" \
                  --query "properties.fqdn" -o tsv 2>/dev/null || true)

                APP_FQDN=$(az containerapp show \
                  --resource-group "$AZURE_RESOURCE_GROUP" \
                  --name "$AZURE_CONTAINER_APP_NAME" \
                  --query "properties.configuration.ingress.fqdn" -o tsv)

                TARGET_FQDN="$APP_FQDN"
                if [ -n "$REVISION_FQDN" ] && [ "$REVISION_FQDN" != "null" ]; then
                  TARGET_FQDN="$REVISION_FQDN"
                fi

                curl --fail --show-error --silent "https://$TARGET_FQDN/health" >/dev/null
              '
          '''
        }
      }
    }

    stage('Promote Blue/Green to 100%') {
      when {
        expression {
          return params.DEPLOY_STRATEGY == 'bluegreen'
        }
      }
      steps {
        script {
          if (params.DEPLOY_ENVIRONMENT == 'prod') {
            timeout(time: 30, unit: 'MINUTES') {
              input message: 'Promote latest revision to 100% traffic in production?', ok: 'Promote'
            }
          }
        }

        withCredentials([
          string(credentialsId: "${params.AZURE_CLIENT_ID_CREDENTIAL_ID}", variable: 'AZURE_CLIENT_ID'),
          string(credentialsId: "${params.AZURE_CLIENT_SECRET_CREDENTIAL_ID}", variable: 'AZURE_CLIENT_SECRET'),
          string(credentialsId: "${params.AZURE_TENANT_ID_CREDENTIAL_ID}", variable: 'AZURE_TENANT_ID')
        ]) {
          sh '''
            set -euo pipefail

            docker run --rm \
              -e AZURE_CLIENT_ID \
              -e AZURE_CLIENT_SECRET \
              -e AZURE_TENANT_ID \
              -e AZURE_SUBSCRIPTION_ID \
              -e AZURE_RESOURCE_GROUP \
              -e AZURE_CONTAINER_APP_NAME \
              -e LATEST_REVISION \
              ${AZURE_CLI_IMAGE} \
              /bin/bash -lc '
                set -euo pipefail
                az login --service-principal -u "$AZURE_CLIENT_ID" -p "$AZURE_CLIENT_SECRET" --tenant "$AZURE_TENANT_ID" >/dev/null
                az account set --subscription "$AZURE_SUBSCRIPTION_ID"
                az containerapp ingress traffic set \
                  --resource-group "$AZURE_RESOURCE_GROUP" \
                  --name "$AZURE_CONTAINER_APP_NAME" \
                  --revision-weight "$LATEST_REVISION=100" >/dev/null
              '
          '''
        }
      }
    }
  }

  post {
    failure {
      script {
        if (!params.ENABLE_FAILURE_SUMMARY) {
          echo 'Phase 6: failure summary disabled by parameter.'
          return
        }

        def tailLines = []
        try {
          tailLines = currentBuild.rawBuild.getLog(400)
        } catch (Exception ex) {
          tailLines = ['Unable to read Jenkins build log from sandbox. Open Console Output for full details.']
        }
        def highlights = tailLines.findAll { line ->
          line ==~ /(?i).*(error|exception|failed|timed out|denied|unable|not found|traceback|panic).*/
        }
        if (highlights.isEmpty()) {
          highlights = tailLines.takeRight(20)
        } else {
          highlights = highlights.takeRight(20)
        }

        def redactLine = { String line ->
          def masked = line ?: ''
          masked = masked.replaceAll(/(?i)(authorization\s*:\s*bearer\s+)[^\s"']+/, '$1***')
          masked = masked.replaceAll(/(?i)(token\s*[=:]\s*)[^\s"']+/, '$1***')
          masked = masked.replaceAll(/(?i)(secret\s*[=:]\s*)[^\s"']+/, '$1***')
          masked = masked.replaceAll(/(?i)(password\s*[=:]\s*)[^\s"']+/, '$1***')
          masked = masked.replaceAll(/(?i)(client_secret\s*[=:]\s*)[^\s"']+/, '$1***')
          masked = masked.replaceAll(/https?:\/\/[^\s"']*(?:token|secret|password|sig)=[^\s"']+/, '***REDACTED_URL***')
          return masked
        }

        highlights = highlights.collect { redactLine(it) }

        def summaryLines = [
          "Build failure summary",
          "Job: ${env.JOB_NAME}",
          "Build: #${env.BUILD_NUMBER}",
          "Result: ${currentBuild.currentResult}",
          "Branch: ${env.BRANCH_NAME ?: 'n/a'}",
          "Commit: ${env.GIT_COMMIT ?: env.SHORT_SHA ?: 'n/a'}",
          "Deploy strategy: ${params.DEPLOY_STRATEGY}",
          "Deploy environment: ${params.DEPLOY_ENVIRONMENT}",
          "Build URL: ${env.BUILD_URL ?: 'n/a'}",
          "",
          "Highlights:"
        ]
        summaryLines.addAll(highlights.collect { "- ${it}" })

        def summaryText = summaryLines.join('\n')
        writeFile file: 'failure-summary.txt', text: summaryText
        archiveArtifacts artifacts: 'failure-summary.txt', onlyIfSuccessful: false

        if (params.NOTIFICATION_CHANNEL == 'none') {
          echo 'Phase 6: notifications disabled (NOTIFICATION_CHANNEL=none).'
          return
        }

        withCredentials([string(credentialsId: "${params.NOTIFICATION_WEBHOOK_CREDENTIAL_ID}", variable: 'NOTIFY_WEBHOOK')]) {
          script {
            def payload
            if (params.NOTIFICATION_CHANNEL == 'teams') {
              payload = groovy.json.JsonOutput.toJson([
                '@type': 'MessageCard',
                '@context': 'http://schema.org/extensions',
                summary: "Jenkins build failed: ${env.JOB_NAME} #${env.BUILD_NUMBER}",
                themeColor: 'E81123',
                title: "${env.JOB_NAME} #${env.BUILD_NUMBER} failed",
                text: summaryText.replace('\n', '\n\n')
              ])
            } else {
              payload = groovy.json.JsonOutput.toJson([
                text: summaryText
              ])
            }

            writeFile file: 'notify-payload.json', text: payload
            sh 'curl -sS -X POST -H "Content-Type: application/json" --data @notify-payload.json "$NOTIFY_WEBHOOK" >/dev/null'
          }
        }
      }
    }

    always {
      sh 'docker compose down -v || true'
      sh 'docker logout ${REGISTRY_URL} || true'
    }
  }
}
