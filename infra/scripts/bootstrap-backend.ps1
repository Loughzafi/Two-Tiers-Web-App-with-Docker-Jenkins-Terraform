param(
  [Parameter(Mandatory = $true)]
  [string]$SubscriptionId,

  [Parameter(Mandatory = $true)]
  [string]$ResourceGroupName,

  [Parameter(Mandatory = $true)]
  [string]$Location,

  [Parameter(Mandatory = $true)]
  [string]$StorageAccountName,

  [Parameter(Mandatory = $false)]
  [string]$ContainerName = "tfstate"
)

$ErrorActionPreference = "Stop"

Write-Host "Setting Azure subscription..."
az account set --subscription $SubscriptionId | Out-Null

Write-Host "Creating resource group if needed..."
az group create --name $ResourceGroupName --location $Location | Out-Null

Write-Host "Creating storage account if needed..."
az storage account create `
  --name $StorageAccountName `
  --resource-group $ResourceGroupName `
  --location $Location `
  --sku Standard_LRS `
  --kind StorageV2 `
  --allow-blob-public-access false `
  --min-tls-version TLS1_2 | Out-Null

Write-Host "Fetching storage account key..."
$accountKey = az storage account keys list `
  --resource-group $ResourceGroupName `
  --account-name $StorageAccountName `
  --query "[0].value" -o tsv

Write-Host "Creating blob container if needed..."
az storage container create `
  --name $ContainerName `
  --account-name $StorageAccountName `
  --account-key $accountKey | Out-Null

Write-Host "Backend bootstrap complete."
Write-Host "Use this in backend.hcl:"
Write-Host "resource_group_name  = \"$ResourceGroupName\""
Write-Host "storage_account_name = \"$StorageAccountName\""
Write-Host "container_name       = \"$ContainerName\""
