param(
    [Parameter(Mandatory = $true)]
    [string]$SubscriptionId,
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroupName,
    [string]$OutputFolder = ".\\evidence-output"
)

$ErrorActionPreference = "Stop"

az account set --subscription $SubscriptionId
New-Item -ItemType Directory -Force -Path $OutputFolder | Out-Null

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$prefix = Join-Path $OutputFolder "compliance-$timestamp"

az resource list --resource-group $ResourceGroupName -o json | Out-File "$prefix-resources.json" -Encoding utf8
az policy state list --resource-group $ResourceGroupName -o json | Out-File "$prefix-policy-state.json" -Encoding utf8
az monitor activity-log list --resource-group $ResourceGroupName --offset 30d -o json | Out-File "$prefix-activity-log-30d.json" -Encoding utf8
az deployment group list --resource-group $ResourceGroupName -o json | Out-File "$prefix-deployments.json" -Encoding utf8

Write-Host "Compliance evidence exported to $OutputFolder"
