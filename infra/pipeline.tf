# Lets GitHub Actions deploy without storing an Azure password in GitHub.
# Azure trusts tokens from this repo's main branch, and nothing else.
resource "azurerm_user_assigned_identity" "pipeline" {
  name                = "id-filevault-pipeline"
  resource_group_name = data.azurerm_resource_group.main.name
  location            = data.azurerm_resource_group.main.location
  tags                = local.tags
}

resource "azurerm_federated_identity_credential" "github_main" {
  name                      = "github-main"
  user_assigned_identity_id = azurerm_user_assigned_identity.pipeline.id
  issuer                    = "https://token.actions.githubusercontent.com"
  audience                  = ["api://AzureADTokenExchange"]
  subject                   = "${var.github_repo}:ref:refs/heads/main"
}

# It can push images and update this one web app. It can't read the vault.
resource "azurerm_role_assignment" "pipeline_pushes_images" {
  scope                            = azurerm_container_registry.main.id
  role_definition_name             = "AcrPush"
  principal_id                     = azurerm_user_assigned_identity.pipeline.principal_id
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "pipeline_deploys_app" {
  scope                            = azurerm_linux_web_app.main.id
  role_definition_name             = "Website Contributor"
  principal_id                     = azurerm_user_assigned_identity.pipeline.principal_id
  skip_service_principal_aad_check = true
}
