// ── Parameters ──────────────────────────────────────────────────────────────────

@description('Azure region for all resources')
param location string = resourceGroup().location

@description('Unique environment name used for resource naming (e.g. petclinic-prod)')
@minLength(3)
@maxLength(20)
param environmentName string

@description('Object ID of the Entra ID user, group, or service principal to set as SQL Server administrator')
param entraAdminObjectId string

@description('Login name (UPN or display name) of the Entra ID SQL administrator — e.g. "you@example.com"')
param entraAdminLogin string

@description('Azure AD tenant ID. Defaults to the subscription tenant.')
param tenantId string = subscription().tenantId

@description('Azure region for SQL Server and databases (may differ from main location if East US is restricted)')
param sqlLocation string = 'eastus2'

// ── Resource Token & Names ──────────────────────────────────────────────────────
var resourceToken    = uniqueString(subscription().id, resourceGroup().id, location, environmentName)
var sqlResourceToken = uniqueString(subscription().id, resourceGroup().id, sqlLocation, environmentName)

var sqlServerName       = 'azsql${sqlResourceToken}'

var logAnalyticsName    = 'azla${resourceToken}'
var appInsightsName     = 'azai${resourceToken}'
var acrName             = 'azacr${resourceToken}'
var managedIdentityName = 'azmi${resourceToken}'
var acaEnvName          = 'azenv${resourceToken}'
var apiGatewayName      = 'azgw${resourceToken}'
var ownerServiceName    = 'azow${resourceToken}'
var petServiceName      = 'azpe${resourceToken}'
var vetServiceName      = 'azve${resourceToken}'
var visitServiceName    = 'azvi${resourceToken}'

// ── Log Analytics Workspace ─────────────────────────────────────────────────────
resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: logAnalyticsName
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
  }
}

// ── Application Insights ────────────────────────────────────────────────────────
resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: appInsightsName
  location: location
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logAnalytics.id
  }
}

// ── Azure Container Registry ────────────────────────────────────────────────────
resource acr 'Microsoft.ContainerRegistry/registries@2023-07-01' = {
  name: acrName
  location: location
  sku: {
    name: 'Basic'
  }
  properties: {
    adminUserEnabled: false
  }
}

// ── User-Assigned Managed Identity ──────────────────────────────────────────────
resource managedIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: managedIdentityName
  location: location
}

// ── AcrPull Role Assignment — MUST be defined BEFORE any container apps ─────────
resource acrPullRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(acr.id, managedIdentity.id, '7f951dda-4ed3-4680-a7ca-43fe172d538d')
  scope: acr
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '7f951dda-4ed3-4680-a7ca-43fe172d538d')
    principalId: managedIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

// ── Container Apps Environment ──────────────────────────────────────────────────
resource acaEnv 'Microsoft.App/managedEnvironments@2024-03-01' = {
  name: acaEnvName
  location: location
  properties: {
    workloadProfiles: [
      {
        name: 'Consumption'
        workloadProfileType: 'Consumption'
      }
    ]
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: logAnalytics.properties.customerId
        sharedKey: logAnalytics.listKeys().primarySharedKey
      }
    }
  }
}

// ── Azure SQL Server ────────────────────────────────────────────────────────────
// Entra ID administrator and azureADOnlyAuthentication must be set inline at
// creation time to satisfy the MCAPS policy AzureSQL_WithoutAzureADOnlyAuthentication_Deny.
resource sqlServer 'Microsoft.Sql/servers@2023-08-01-preview' = {
  name: sqlServerName
  location: sqlLocation
  properties: {
    minimalTlsVersion: '1.2'
    publicNetworkAccess: 'Enabled'
    administrators: {
      administratorType: 'ActiveDirectory'
      login: entraAdminLogin
      sid: entraAdminObjectId
      tenantId: tenantId
      azureADOnlyAuthentication: true
    }
  }
}

// ── Allow Azure-hosted services to reach SQL Server ────────────────────────────
resource allowAzureServices 'Microsoft.Sql/servers/firewallRules@2023-08-01-preview' = {
  parent: sqlServer
  name: 'AllowAllAzureIPs'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '0.0.0.0'
  }
}

// ── Azure SQL Databases (one per microservice) ──────────────────────────────────
resource ownerDb 'Microsoft.Sql/servers/databases@2023-08-01-preview' = {
  parent: sqlServer
  name: 'ownerdb'
  location: sqlLocation
  sku: {
    name: 'GP_S_Gen5'
    tier: 'GeneralPurpose'
    family: 'Gen5'
    capacity: 1
  }
  properties: {
    collation: 'SQL_Latin1_General_CP1_CI_AS'
    autoPauseDelay: 60
    minCapacity: json('0.5')
  }
}

resource petDb 'Microsoft.Sql/servers/databases@2023-08-01-preview' = {
  parent: sqlServer
  name: 'petdb'
  location: sqlLocation
  sku: {
    name: 'GP_S_Gen5'
    tier: 'GeneralPurpose'
    family: 'Gen5'
    capacity: 1
  }
  properties: {
    collation: 'SQL_Latin1_General_CP1_CI_AS'
    autoPauseDelay: 60
    minCapacity: json('0.5')
  }
}

resource vetDb 'Microsoft.Sql/servers/databases@2023-08-01-preview' = {
  parent: sqlServer
  name: 'vetdb'
  location: sqlLocation
  sku: {
    name: 'GP_S_Gen5'
    tier: 'GeneralPurpose'
    family: 'Gen5'
    capacity: 1
  }
  properties: {
    collation: 'SQL_Latin1_General_CP1_CI_AS'
    autoPauseDelay: 60
    minCapacity: json('0.5')
  }
}

resource visitDb 'Microsoft.Sql/servers/databases@2023-08-01-preview' = {
  parent: sqlServer
  name: 'visitdb'
  location: sqlLocation
  sku: {
    name: 'GP_S_Gen5'
    tier: 'GeneralPurpose'
    family: 'Gen5'
    capacity: 1
  }
  properties: {
    collation: 'SQL_Latin1_General_CP1_CI_AS'
    autoPauseDelay: 60
    minCapacity: json('0.5')
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Container Apps
// ── api-gateway ── EXTERNAL ingress (sole public endpoint) ─────────────────────
// ═══════════════════════════════════════════════════════════════════════════════
resource apiGateway 'Microsoft.App/containerApps@2024-03-01' = {
  name: apiGatewayName
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentity.id}': {}
    }
  }
  dependsOn: [acrPullRole]
  properties: {
    environmentId: acaEnv.id
    configuration: {
      registries: [
        {
          server: acr.properties.loginServer
          identity: managedIdentity.id
        }
      ]
      ingress: {
        external: true
        targetPort: 80
        transport: 'http'
        corsPolicy: {
          allowedOrigins: ['*']
          allowedMethods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS']
          allowedHeaders: ['*']
          allowCredentials: false
        }
      }
    }
    template: {
      containers: [
        {
          name: 'api-gateway'
          image: 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'
          resources: {
            cpu: json('0.25')
            memory: '0.5Gi'
          }
          env: [
            { name: 'OWNER_SERVICE_URL', value: 'http://${ownerServiceName}' }
            { name: 'PET_SERVICE_URL',   value: 'http://${petServiceName}' }
            { name: 'VISIT_SERVICE_URL', value: 'http://${visitServiceName}' }
            { name: 'VET_SERVICE_URL',   value: 'http://${vetServiceName}' }
            { name: 'AZURE_CLIENT_ID',   value: managedIdentity.properties.clientId }
          ]
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 3
      }
    }
  }
}

// ── owner-service ── INTERNAL ingress only (no public exposure) ─────────────────
resource ownerService 'Microsoft.App/containerApps@2024-03-01' = {
  name: ownerServiceName
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentity.id}': {}
    }
  }
  dependsOn: [acrPullRole]
  properties: {
    environmentId: acaEnv.id
    configuration: {
      registries: [
        {
          server: acr.properties.loginServer
          identity: managedIdentity.id
        }
      ]
      ingress: {
        external: false
        targetPort: 80
        transport: 'http'
        corsPolicy: {
          allowedOrigins: ['*']
          allowedMethods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS']
          allowedHeaders: ['*']
          allowCredentials: false
        }
      }
    }
    template: {
      containers: [
        {
          name: 'owner-service'
          image: 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'
          resources: {
            cpu: json('0.25')
            memory: '0.5Gi'
          }
          env: [
            { name: 'AZURE_CLIENT_ID', value: managedIdentity.properties.clientId }
            { name: 'JPA_DDL_AUTO',    value: 'validate' }
            { name: 'SQL_INIT_MODE',   value: 'never' }
          ]
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 3
      }
    }
  }
}

// ── pet-service ── INTERNAL ingress only ───────────────────────────────────────
resource petService 'Microsoft.App/containerApps@2024-03-01' = {
  name: petServiceName
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentity.id}': {}
    }
  }
  dependsOn: [acrPullRole]
  properties: {
    environmentId: acaEnv.id
    configuration: {
      registries: [
        {
          server: acr.properties.loginServer
          identity: managedIdentity.id
        }
      ]
      ingress: {
        external: false
        targetPort: 80
        transport: 'http'
        corsPolicy: {
          allowedOrigins: ['*']
          allowedMethods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS']
          allowedHeaders: ['*']
          allowCredentials: false
        }
      }
    }
    template: {
      containers: [
        {
          name: 'pet-service'
          image: 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'
          resources: {
            cpu: json('0.25')
            memory: '0.5Gi'
          }
          env: [
            { name: 'OWNER_SERVICE_URL', value: 'http://${ownerServiceName}' }
            { name: 'AZURE_CLIENT_ID',   value: managedIdentity.properties.clientId }
            { name: 'JPA_DDL_AUTO',      value: 'validate' }
            { name: 'SQL_INIT_MODE',     value: 'never' }
          ]
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 3
      }
    }
  }
}

// ── vet-service ── INTERNAL ingress only ───────────────────────────────────────
resource vetService 'Microsoft.App/containerApps@2024-03-01' = {
  name: vetServiceName
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentity.id}': {}
    }
  }
  dependsOn: [acrPullRole]
  properties: {
    environmentId: acaEnv.id
    configuration: {
      registries: [
        {
          server: acr.properties.loginServer
          identity: managedIdentity.id
        }
      ]
      ingress: {
        external: false
        targetPort: 80
        transport: 'http'
        corsPolicy: {
          allowedOrigins: ['*']
          allowedMethods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS']
          allowedHeaders: ['*']
          allowCredentials: false
        }
      }
    }
    template: {
      containers: [
        {
          name: 'vet-service'
          image: 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'
          resources: {
            cpu: json('0.25')
            memory: '0.5Gi'
          }
          env: [
            { name: 'AZURE_CLIENT_ID', value: managedIdentity.properties.clientId }
            { name: 'JPA_DDL_AUTO',    value: 'validate' }
            { name: 'SQL_INIT_MODE',   value: 'never' }
          ]
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 3
      }
    }
  }
}

// ── visit-service ── INTERNAL ingress only ─────────────────────────────────────
resource visitService 'Microsoft.App/containerApps@2024-03-01' = {
  name: visitServiceName
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${managedIdentity.id}': {}
    }
  }
  dependsOn: [acrPullRole]
  properties: {
    environmentId: acaEnv.id
    configuration: {
      registries: [
        {
          server: acr.properties.loginServer
          identity: managedIdentity.id
        }
      ]
      ingress: {
        external: false
        targetPort: 80
        transport: 'http'
        corsPolicy: {
          allowedOrigins: ['*']
          allowedMethods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS']
          allowedHeaders: ['*']
          allowCredentials: false
        }
      }
    }
    template: {
      containers: [
        {
          name: 'visit-service'
          image: 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'
          resources: {
            cpu: json('0.25')
            memory: '0.5Gi'
          }
          env: [
            { name: 'PET_SERVICE_URL',  value: 'http://${petServiceName}' }
            { name: 'AZURE_CLIENT_ID',  value: managedIdentity.properties.clientId }
            { name: 'JPA_DDL_AUTO',     value: 'validate' }
            { name: 'SQL_INIT_MODE',    value: 'never' }
          ]
        }
      ]
      scale: {
        minReplicas: 1
        maxReplicas: 3
      }
    }
  }
}

// ── Outputs ─────────────────────────────────────────────────────────────────────
@description('Public HTTPS URL of the api-gateway (only public endpoint)')
output apiGatewayUrl string = 'https://${apiGateway.properties.configuration.ingress.fqdn}'

@description('Azure Container Registry login server')
output acrLoginServer string = acr.properties.loginServer

@description('ACR resource name')
output acrResourceName string = acr.name

@description('User-Assigned Managed Identity client ID')
output managedIdentityClientId string = managedIdentity.properties.clientId

@description('User-Assigned Managed Identity resource ID')
output managedIdentityResourceId string = managedIdentity.id

@description('SQL Server fully-qualified domain name')
output sqlServerFqdn string = sqlServer.properties.fullyQualifiedDomainName

@description('SQL Server resource name')
output sqlServerResourceName string = sqlServer.name

@description('Container Apps Environment name')
output containerAppsEnvName string = acaEnv.name

@description('Container App names (needed for Service Connector commands)')
output apiGatewayAppName   string = apiGateway.name
output ownerServiceAppName string = ownerService.name
output petServiceAppName   string = petService.name
output vetServiceAppName   string = vetService.name
output visitServiceAppName string = visitService.name

@description('JDBC URLs for each service (ActiveDirectoryDefault = Managed Identity)')
output ownerServiceJdbcUrl string = 'jdbc:sqlserver://${sqlServer.properties.fullyQualifiedDomainName}:1433;database=ownerdb;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;authentication=ActiveDirectoryDefault'
output petServiceJdbcUrl   string = 'jdbc:sqlserver://${sqlServer.properties.fullyQualifiedDomainName}:1433;database=petdb;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;authentication=ActiveDirectoryDefault'
output vetServiceJdbcUrl   string = 'jdbc:sqlserver://${sqlServer.properties.fullyQualifiedDomainName}:1433;database=vetdb;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;authentication=ActiveDirectoryDefault'
output visitServiceJdbcUrl string = 'jdbc:sqlserver://${sqlServer.properties.fullyQualifiedDomainName}:1433;database=visitdb;encrypt=true;trustServerCertificate=false;hostNameInCertificate=*.database.windows.net;loginTimeout=30;authentication=ActiveDirectoryDefault'
