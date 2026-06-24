param(
  [Parameter(Mandatory = $true)]
  [string]$SubscriptionId,

  [Parameter(Mandatory = $true)]
  [string]$KeyVaultName
)

$ErrorActionPreference = "Stop"

az account set --subscription $SubscriptionId | Out-Null

$dbId = az keyvault secret show --vault-name $KeyVaultName --name "db-password" --query id -o tsv
$rootId = az keyvault secret show --vault-name $KeyVaultName --name "mysql-root-password" --query id -o tsv

Write-Host "key_vault_secret_ids = {"
Write-Host "  db-password         = \"$dbId\""
Write-Host "  mysql-root-password = \"$rootId\""
Write-Host "}"
