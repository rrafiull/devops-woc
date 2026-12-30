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
