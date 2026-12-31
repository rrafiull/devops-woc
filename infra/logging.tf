# Collects the web app's logs in one place, where they can be searched
resource "azurerm_log_analytics_workspace" "main" {
  name                = "log-filevault"
  resource_group_name = data.azurerm_resource_group.main.name
  location            = data.azurerm_resource_group.main.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  daily_quota_gb      = 0.5 # stops a runaway log from running up a bill
  tags                = local.tags
}

resource "azurerm_monitor_diagnostic_setting" "web_app" {
  name                       = "send-to-log-analytics"
  target_resource_id         = azurerm_linux_web_app.main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  # What the app prints, including its errors
  enabled_log {
    category = "AppServiceConsoleLogs"
  }

  # Every request, with its status and how long it took
  enabled_log {
    category = "AppServiceHTTPLogs"
  }

  # Containers being pulled, started and stopped
  enabled_log {
    category = "AppServicePlatformLogs"
  }
}
