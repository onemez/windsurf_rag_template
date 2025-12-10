hparam location string
param environment string
param tags object
param appInsightsName string
param actionGroupName string
param actionGroupEmail string

// Application Insights with enhanced configuration for RAG
resource appInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: appInsightsName
  location: location
  tags: union(tags, {
    'monitoring-type': 'rag-deployment'
  })
  kind: 'web'
  properties: {
    Application_Type: 'web'
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
    DisableIpMasking: true
    SamplingPercentage: 100
    RetentionInDays: 90
    DisableLocalAuth: false
  }
}

// Action Group with multiple notification channels
resource actionGroup 'microsoft.insights/actionGroups@2023-01-01' = {
  name: actionGroupName
  location: 'global'
  tags: tags
  properties: {
    groupShortName: 'rag-alerts'
    enabled: true
    emailReceivers: [
      {
        name: 'EmailAdmin'
        emailAddress: actionGroupEmail
        status: 'Enabled'
        useCommonAlertSchema: true
      }
    ]
    smsReceivers: [
      {
        name: 'SMSAdmin'
        countryCode: '1'
        phoneNumber: '4255551212' // Replace with actual number
        status: 'Enabled'
      }
    ]
    webhookReceivers: [
      {
        name: 'WebhookEndpoint'
        serviceUri: 'https://your-webhook-url.com/alert' // Replace with actual webhook
        useCommonAlertSchema: true
      }
    ]
  }
}

// Base properties for alert rules
var alertCommonProperties = {
  location: location
  tags: tags
  properties: {
    enabled: true
    scopes: [appInsights.id]
    evaluationFrequency: 'PT5M'
    windowSize: 'PT5M'
    actions: {
      actionGroups: [actionGroup.id]
    }
  }
}

// 1. High Latency Alert
resource highLatencyAlert 'microsoft.insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'rag-high-latency-${environment}'
  ...alertCommonProperties
  properties: {
    ...alertCommonProperties.properties
    description: 'Alert when RAG request latency exceeds 2 seconds'
    severity: 2
    criteria: {
      allOf: [
        {
          query: '''
            requests
            | where timestamp > ago(5m)
            | where name startswith 'RAG.'
            | summarize avg(duration) by name, cloud_RoleInstance
            | where avg_duration > 2000 // 2 seconds in ms
          '''
          timeAggregation: 'Average'
          operator: 'GreaterThan'
          threshold: 2000
          failingPeriods: {
            numberOfEvaluationPeriods: 2
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
  }
}

// 2. Error Rate Alert
resource errorRateAlert 'microsoft.insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'rag-error-rate-${environment}'
  ...alertCommonProperties
  properties: {
    ...alertCommonProperties.properties
    description: 'Alert when RAG error rate exceeds 5%'
    severity: 1
    criteria: {
      allOf: [
        {
          query: '''
            let total = requests
              | where timestamp > ago(5m)
              | where name startswith 'RAG.'
              | count;
            let errors = requests
              | where timestamp > ago(5m)
              | where name startswith 'RAG.'
              | where success == false
              | count;
            print error_rate = toreal(errors) / toreal(total) * 100
          '''
          timeAggregation: 'Last'
          operator: 'GreaterThan'
          threshold: 5 // 5% error rate
          failingPeriods: {
            numberOfEvaluationPeriods: 2
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
  }
}

// 3. High Token Usage Alert
resource tokenUsageAlert 'microsoft.insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'rag-token-usage-${environment}'
  ...alertCommonProperties
  properties: {
    ...alertCommonProperties.properties
    description: 'Alert when token usage per request is unusually high'
    severity: 2
    criteria: {
      allOf: [
        {
          query: '''
            customMetrics
            | where timestamp > ago(5m)
            | where name == 'TokensUsed'
            | summarize avg(value) by cloud_RoleInstance
            | where avg_value > 2000 // Threshold for token usage
          '''
          timeAggregation: 'Average'
          operator: 'GreaterThan'
          threshold: 2000
          failingPeriods: {
            numberOfEvaluationPeriods: 2
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
  }
}

// 4. Embedding Generation Latency Alert
resource embeddingLatencyAlert 'microsoft.insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'rag-embedding-latency-${environment}'
  ...alertCommonProperties
  properties: {
    ...alertCommonProperties.properties
    description: 'Alert when embedding generation takes too long'
    severity: 2
    criteria: {
      allOf: [
        {
          query: '''
            dependencies
            | where timestamp > ago(5m)
            | where name == 'GenerateEmbedding'
            | where success == 'True'
            | summarize avg(duration) by cloud_RoleInstance
            | where avg_duration > 5000 // 5 seconds
          '''
          timeAggregation: 'Average'
          operator: 'GreaterThan'
          threshold: 5000
          failingPeriods: {
            numberOfEvaluationPeriods: 2
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
  }
}

// 5. Vector Store Query Latency Alert
resource vectorQueryLatencyAlert 'microsoft.insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'rag-vector-query-latency-${environment}'
  ...alertCommonProperties
  properties: {
    ...alertCommonProperties.properties
    description: 'Alert when vector store queries take too long'
    severity: 2
    criteria: {
      allOf: [
        {
          query: '''
            dependencies
            | where timestamp > ago(5m)
            | where name == 'QueryVectorStore'
            | where success == 'True'
            | summarize avg(duration) by cloud_RoleInstance
            | where avg_duration > 3000 // 3 seconds
          '''
          timeAggregation: 'Average'
          operator: 'GreaterThan'
          threshold: 3000
          failingPeriods: {
            numberOfEvaluationPeriods: 2
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
  }
}

// 6. Low Confidence Response Alert
resource lowConfidenceAlert 'microsoft.insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'rag-low-confidence-${environment}'
  ...alertCommonProperties
  properties: {
    ...alertCommonProperties.properties
    description: 'Alert when response confidence is below threshold'
    severity: 3
    criteria: {
      allOf: [
        {
          query: '''
            customEvents
            | where timestamp > ago(5m)
            | where name == 'RAG.ResponseGenerated'
            | extend confidence = toreal(customDimensions['ConfidenceScore'])
            | where confidence < 0.7 // 70% confidence threshold
            | summarize count() by cloud_RoleInstance
            | where count_ > 10 // More than 10 low confidence responses
          '''
          timeAggregation: 'Count'
          operator: 'GreaterThan'
          threshold: 0
          failingPeriods: {
            numberOfEvaluationPeriods: 1
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
  }
}

// 7. High Memory Usage Alert
resource memoryUsageAlert 'microsoft.insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'rag-high-memory-${environment}'
  ...alertCommonProperties
  properties: {
    ...alertCommonProperties.properties
    description: 'Alert when memory usage is high'
    severity: 1
    criteria: {
      allOf: [
        {
          query: '''
            performanceCounters
            | where timestamp > ago(5m)
            | where counterName == 'Process Private Bytes'
            | where instanceName == '_Total'
            | extend memoryMB = value / (1024 * 1024)
            | where memoryMB > 2048 // 2GB threshold
          '''
          timeAggregation: 'Average'
          operator: 'GreaterThan'
          threshold: 2048000000 // 2GB in bytes
          failingPeriods: {
            numberOfEvaluationPeriods: 3
            minFailingPeriodsToAlert: 2
          }
        }
      ]
    }
  }
}

// 8. High CPU Usage Alert
resource cpuUsageAlert 'microsoft.insights/scheduledQueryRules@2023-03-15-preview' = {
  name: 'rag-high-cpu-${environment}'
  ...alertCommonProperties
  properties: {
    ...alertCommonProperties.properties
    description: 'Alert when CPU usage is high'
    severity: 1
    criteria: {
      allOf: [
        {
          query: '''
            performanceCounters
            | where timestamp > ago(5m)
            | where counterName == '% Processor Time'
            | where instanceName == '_Total'
            | where value > 80 // 80% CPU usage
          '''
          timeAggregation: 'Average'
          operator: 'GreaterThan'
          threshold: 80
          failingPeriods: {
            numberOfEvaluationPeriods: 3
            minFailingPeriodsToAlert: 2
          }
        }
      ]
    }
  }
}

// 9. Custom Metrics Dashboard
resource dashboard 'Microsoft.Portal/dashboards@2020-09-01-preview' = {
  name: 'rag-monitoring-dashboard-${environment}'
  location: 'eastus' // Must be a valid region for dashboards
  tags: tags
  properties: {
    lenses: [
      {
        order: 0
        parts: [
          {
            position: {
              x: 0
              y: 0
              rowSpan: 4
              colSpan: 6
            }
            metadata: {
              inputs: [
                {
                  name: 'id'
                  value: '${appInsights.id}/query/Logs?query=requests%0A%7C+where+name+startswith+%27RAG.%27%0A%7C+summarize+count()%2C+avg(duration)%2C+percentile(duration%2C+95)+by+name%0A%7C+order+by+count_+desc&timespan=P1D&widgetTitle=Request+Metrics'
                }
              ]
              type: 'Extension/Microsoft_OperationsManagementSuite_Workspace/ViewTemplate'
              settings: {}
            }
          }
          {
            position: {
              x: 6
              y: 0
              rowSpan: 4
              colSpan: 6
            }
            metadata: {
              inputs: [
                {
                  name: 'id'
                  value: '${appInsights.id}/query/Logs?query=customMetrics%0A%7C+where+name+%3D%3D+%27TokensUsed%27%0A%7C+summarize+avg(value)%2C+sum(value)+by+cloud_RoleInstance%0A%7C+order+by+avg_value+desc&timespan=P1D&widgetTitle=Token+Usage+by+Instance'
                }
              ]
              type: 'Extension/Microsoft_OperationsManagementSuite_Workspace/ViewTemplate'
              settings: {}
            }
          }
        ]
      }
    ]
  }
}

// Outputs
output appInsightsKey string = appInsights.properties.InstrumentationKey
output appInsightsAppId string = appInsights.properties.AppId
output appInsightsConnectionString string = appInsights.properties.ConnectionString
output dashboardId string = dashboard.id
