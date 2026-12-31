output "registry_url" {
  description = "Address to push images to"
  value       = azurerm_container_registry.main.login_server
}

output "cluster_name" {
  description = "Name of the Kubernetes cluster"
  value       = azurerm_kubernetes_cluster.main.name
}

output "connect_command" {
  description = "Run this to point kubectl at the cluster"
  value       = "az aks get-credentials --resource-group ${data.azurerm_resource_group.main.name} --name ${azurerm_kubernetes_cluster.main.name}"
}

output "web_app_url" {
  description = "Address of the live site"
  value       = "https://${azurerm_linux_web_app.main.default_hostname}"
}

output "pipeline_client_id" {
  description = "Goes in the GitHub variable AZURE_CLIENT_ID"
  value       = azurerm_user_assigned_identity.pipeline.client_id
}

output "log_workspace_id" {
  description = "Use this to search the logs with the Azure CLI"
  value       = azurerm_log_analytics_workspace.main.workspace_id
}
