param(
    [Parameter(Mandatory = $true)]
    [string]$SubscriptionId,
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroupName,
    [string]$InitiativeName = "contoso-irap-aligned-baseline",
    [ValidateSet("DoNotEnforce", "Default")]
    [string]$EnforcementMode = "DoNotEnforce"
)

$ErrorActionPreference = "Stop"

az account set --subscription $SubscriptionId

$definitionPath = Join-Path $PSScriptRoot "..\policy\policy-initiative-irapaligned.json"
$parameterPath = Join-Path $PSScriptRoot "..\policy\policy-parameters.json"
$scope = "/subscriptions/$SubscriptionId/resourceGroups/$ResourceGroupName"

Write-Host "Creating/updating policy initiative definition..."
az policy set-definition create `
  --name $InitiativeName `
  --display-name "Contoso IRAP-aligned baseline" `
  --definitions $definitionPath `
  --subscription $SubscriptionId | Out-Null

Write-Host "Assigning policy initiative to scope: $scope"
az policy assignment create `
  --name "$InitiativeName-assignment" `
  --scope $scope `
  --policy-set-definition $InitiativeName `
  --params $parameterPath `
  --enforcement-mode $EnforcementMode | Out-Null

Write-Host "Policy initiative assigned. Triggering compliance scan..."
az policy state trigger-scan --resource-group $ResourceGroupName | Out-Null

Write-Host "Done. Review compliance in Azure Policy > Compliance."
