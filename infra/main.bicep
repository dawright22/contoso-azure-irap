// Contoso Web on Azure — IRAP-oriented baseline
// This template provides a hardened baseline and evidence-friendly telemetry.

targetScope = 'resourceGroup'

@description('Azure region for all resources')
param location string = resourceGroup().location

@description('Application name used for resource naming')
param appName string = 'contoso-web'

@description('Environment (dev, staging, prod)')
@allowed(['dev', 'staging', 'prod'])
param environment string = 'prod'

@description('Node.js environment')
param nodeEnv string = 'production'

@description('App Service SKU')
param appServiceSkuName string = 'B1'

@description('App Service SKU tier')
param appServiceSkuTier string = 'Basic'

@description('Enable Key Vault deployment')
param deployKeyVault bool = true

@description('Enable storage account deployment (backup/evidence storage baseline)')
param deployStorage bool = true

@description('Key Vault public network access setting')
@allowed([
  'Enabled'
  'Disabled'
])
param keyVaultPublicNetworkAccess string = 'Enabled'

@description('Application-level secret value placeholder stored in Key Vault')
@secure()
param exampleAppSecretValue string = ''

@description('Allowed inbound IP CIDR ranges for App Service. Empty means unrestricted at app level.')
param appAllowedIpCidrs array = []

@description('Allow SCM/Kudu endpoint from all sources')
param allowScmFromAny bool = false

// --- Naming ---
var suffix = '${appName}-${environment}'
var appServicePlanName = 'asp-${suffix}'
var webAppName = 'app-${suffix}-${uniqueString(resourceGroup().id)}'
var appInsightsName = 'appi-${suffix}'
var logAnalyticsName = 'log-${suffix}'
var keyVaultName = 'kv-${take(uniqueString(resourceGroup().id, appName, environment), 18)}'
var storageAccountName = 'st${take(uniqueString(resourceGroup().id, appName, environment), 18)}'
var tags = {
  Environment: environment
  Project: appName
  ManagedBy: 'github-actions'
  ComplianceBaseline: 'IRAP-aligned'
}

var appIpRestrictionRules = [
  for (cidr, i) in appAllowedIpCidrs: {
    ipAddress: cidr
    action: 'Allow'
    priority: 100 + i
    name: 'allow-ip-${i}'
    description: 'Approved ingress range'
  }
]

// --- Log Analytics Workspace ---
resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: logAnalyticsName
  location: location
  tags: tags
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 90
  }
}

// --- Application Insights ---
resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: appInsightsName
  location: location
  kind: 'web'
  tags: tags
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logAnalytics.id
    RetentionInDays: 90
  }
}

// --- Key Vault ---
resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = if (deployKeyVault) {
  name: keyVaultName
  location: location
  tags: tags
  properties: {
    tenantId: subscription().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    enableRbacAuthorization: true
    enabledForTemplateDeployment: false
    enabledForDeployment: false
    enabledForDiskEncryption: false
    enableSoftDelete: true
    enablePurgeProtection: true
    softDeleteRetentionInDays: 90
    publicNetworkAccess: keyVaultPublicNetworkAccess
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
    }
  }
}

resource appSecret 'Microsoft.KeyVault/vaults/secrets@2023-07-01' = if (deployKeyVault) {
  parent: keyVault
  name: 'app-example-setting'
  properties: {
    value: exampleAppSecretValue
    attributes: {
      enabled: true
    }
    contentType: 'text/plain'
  }
}

// --- Storage account baseline ---
resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = if (deployStorage) {
  name: storageAccountName
  location: location
  tags: tags
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    minimumTlsVersion: 'TLS1_2'
    supportsHttpsTrafficOnly: true
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    publicNetworkAccess: 'Enabled'
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
    }
    encryption: {
      keySource: 'Microsoft.Storage'
      services: {
        blob: {
          enabled: true
          keyType: 'Account'
        }
        file: {
          enabled: true
          keyType: 'Account'
        }
      }
    }
  }
}

// --- App Service Plan ---
resource appServicePlan 'Microsoft.Web/serverfarms@2023-12-01' = {
  name: appServicePlanName
  location: location
  kind: 'linux'
  tags: tags
  sku: {
    name: appServiceSkuName
    tier: appServiceSkuTier
  }
  properties: {
    reserved: true // Required for Linux
  }
}

// --- Web App (Node 20 LTS) ---
resource webApp 'Microsoft.Web/sites@2023-12-01' = {
  name: webAppName
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    serverFarmId: appServicePlan.id
    httpsOnly: true
    publicNetworkAccess: 'Enabled'
    siteConfig: {
      linuxFxVersion: 'NODE|20-lts'
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
      scmMinTlsVersion: '1.2'
      http20Enabled: true
      alwaysOn: true
      appCommandLine: 'npm start'
      ipSecurityRestrictions: appIpRestrictionRules
      ipSecurityRestrictionsDefaultAction: length(appAllowedIpCidrs) > 0 ? 'Deny' : 'Allow'
      scmIpSecurityRestrictionsUseMain: !allowScmFromAny
      appSettings: [
        { name: 'NODE_ENV', value: nodeEnv }
        { name: 'APPLICATIONINSIGHTS_CONNECTION_STRING', value: appInsights.properties.ConnectionString }
        { name: 'WEBSITE_NODE_DEFAULT_VERSION', value: '~20' }
        { name: 'SCM_DO_BUILD_DURING_DEPLOYMENT', value: 'false' }
        {
          name: 'EXAMPLE_SETTING'
          value: deployKeyVault ? '@Microsoft.KeyVault(SecretUri=${appSecret!.properties.secretUriWithVersion})' : 'not-configured'
        }
      ]
      healthCheckPath: '/'
    }
  }
}

@description('Built-in role: Key Vault Secrets User')
resource keyVaultSecretsUserRoleAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (deployKeyVault) {
  name: guid(keyVault.id, webApp.id, '4633458b-17de-408a-b874-0445c86b69e6')
  scope: keyVault
  properties: {
    principalId: webApp.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '4633458b-17de-408a-b874-0445c86b69e6')
  }
}

// --- Diagnostics: centralised evidence and security telemetry ---
resource webAppDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: '${webApp.name}-diag'
  scope: webApp
  properties: {
    workspaceId: logAnalytics.id
    logs: [
      {
        categoryGroup: 'allLogs'
        enabled: true
      }
    ]
    metrics: [
      {
        category: 'AllMetrics'
        enabled: true
      }
    ]
  }
}

resource appServicePlanDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: '${appServicePlan.name}-diag'
  scope: appServicePlan
  properties: {
    workspaceId: logAnalytics.id
    metrics: [
      {
        category: 'AllMetrics'
        enabled: true
      }
    ]
  }
}

resource keyVaultDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (deployKeyVault) {
  name: '${keyVault.name}-diag'
  scope: keyVault
  properties: {
    workspaceId: logAnalytics.id
    logs: [
      {
        categoryGroup: 'allLogs'
        enabled: true
      }
    ]
    metrics: [
      {
        category: 'AllMetrics'
        enabled: true
      }
    ]
  }
}

resource storageDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (deployStorage) {
  name: '${storage.name}-diag'
  scope: storage
  properties: {
    workspaceId: logAnalytics.id
    logs: [
      {
        categoryGroup: 'allLogs'
        enabled: true
      }
    ]
    metrics: [
      {
        category: 'AllMetrics'
        enabled: true
      }
    ]
  }
}

// --- Outputs ---
output webAppName string = webApp.name
output webAppUrl string = 'https://${webApp.properties.defaultHostName}'
output appInsightsName string = appInsights.name
output resourceGroupName string = resourceGroup().name
output keyVaultName string = deployKeyVault ? keyVault.name : 'not-deployed'
output storageAccountName string = deployStorage ? storage.name : 'not-deployed'
