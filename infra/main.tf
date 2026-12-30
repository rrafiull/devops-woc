locals {
  tags = {
    project    = "filevault"
    managed_by = "terraform"
  }
}

# Created by hand and also holds the storage account, so only read it here.
# That way, terraform destroy can't delete it.
data "azurerm_resource_group" "main" {
  name = var.resource_group_name
}

# Stores the FileVault images
resource "azurerm_container_registry" "main" {
  name                = var.registry_name
  resource_group_name = data.azurerm_resource_group.main.name
  location            = data.azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = false
  tags                = local.tags

  # Azure controls this now. Ignoring it stops Terraform from trying to
  # delete and recreate the registry if the value differs.
  lifecycle {
    ignore_changes = [zone_redundancy_enabled]
  }
}

# Runs the FileVault containers
resource "azurerm_kubernetes_cluster" "main" {
  name                = var.cluster_name
  resource_group_name = data.azurerm_resource_group.main.name
  location            = data.azurerm_resource_group.main.location
  dns_prefix          = var.cluster_name
  sku_tier            = "Free"

  default_node_pool {
    name       = "default"
    vm_size    = var.node_size
    node_count = var.node_count

    upgrade_settings {
      max_surge = "10%"
    }
  }

  # Add nodes ourselves rather than letting Azure do it, to control cost
  node_provisioning_profile {
    mode = "Manual"
  }

  # Azure manages this identity, so there's no password to store
  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    load_balancer_sku   = "standard"
  }

  tags = local.tags
}

# Lets the cluster pull images from the registry, and nothing more
resource "azurerm_role_assignment" "cluster_pulls_images" {
  scope                            = azurerm_container_registry.main.id
  role_definition_name             = "AcrPull"
  principal_id                     = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
  skip_service_principal_aad_check = true
}
