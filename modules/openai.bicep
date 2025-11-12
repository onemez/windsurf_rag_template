param location string
param environment string
param tags object

// Azure OpenAI Service
resource openai 'Microsoft.CognitiveServices/accounts@2023-05-01' = {
  name: 'oai-rag-${environment}'
  location: location
  tags: tags
  sku: {
    name: 'S0'
  }
  kind: 'OpenAI'
  properties: {
    customSubDomainName: 'oai-rag-${environment}'
    publicNetworkAccess: 'Enabled'
    networkAcls: {
      defaultAction: 'Deny'
    }
  }
}

// Deploy GPT-4 model
resource deployment 'Microsoft.CognitiveServices/accounts/deployments@2023-05-01' = {
  name: '${openai.name}/gpt-4'
  properties: {
    model: {
      format: 'OpenAI'
      name: 'gpt-4'
      version: '0613'
    }
    scaleSettings: {
      scaleType: 'Standard'
    }
  }
}

// Outputs
output endpoint string = openai.properties.endPoint
output primaryKey string = listKeys(openai.id, openai.apiVersion).key1
