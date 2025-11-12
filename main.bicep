targetScope = 'resourceGroup'

// Parameters
@description('The location to deploy the resources to')
param location string = resourceGroup().location

@description('Environment name (dev, test, prod)')
@allowed([
  'dv'
  'ua'
  'dev'
  'test'
  'prod'
])
param environment string = 'dv'

@description('Tags to apply to all resources')
param tags object = {
  environment: environment
  application: 'rag-application'
  managedBy: 'bicep'
}

// Modules
module network './modules/network.bicep' = {
  name: 'network-deployment'
  params: {
    location: location
    environment: environment
    tags: tags
  }
}

module openai './modules/openai.bicep' = {
  name: 'openai-deployment'
  params: {
    location: location
    environment: environment
    tags: tags
  }
}

module search './modules/search.bicep' = {
  name: 'search-deployment'
  params: {
    location: location
    environment: environment
    tags: tags
  }
  dependsOn: [
    network
  ]
}

module storage './modules/storage.bicep' = {
  name: 'storage-deployment'
  params: {
    location: location
    environment: environment
    tags: tags
  }
}

module monitoring './modules/monitoring.bicep' = {
  name: 'monitoring-deployment'
  params: {
    location: location
    environment: environment
    tags: tags
    appInsightsName: 'appi-rag-${environment}'
    actionGroupName: 'ag-rag-${environment}'
    actionGroupEmail: 'your-email@example.com'
  }
  dependsOn: [
    openai
    search
  ]
}

// Outputs
output openaiEndpoint string = openai.outputs.endpoint
output searchEndpoint string = search.outputs.endpoint
output storageConnectionString string = storage.outputs.connectionString
output appInsightsKey string = monitoring.outputs.appInsightsKey
