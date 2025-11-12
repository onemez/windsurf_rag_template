param location string
param environment string
param tags object

// Azure AI Search
resource searchService 'Microsoft.Search/searchServices@2023-11-01' = {
  name: 'search-rag-${environment}'
  location: location
  tags: tags
  sku: {
    name: 'standard'
  }
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    hostingMode: 'default'
    publicNetworkAccess: 'enabled'
    networkRuleSet: {
      ipRules: []
    }
  }
}

// Outputs
output endpoint string = 'https://${searchService.name}.search.windows.net'
output adminKey string = listAdminKeys(searchService.id, searchService.apiVersion).primaryKey
