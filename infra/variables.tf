variable "resource_group_name" {
  description = "Existing resource group that holds the project"
  type        = string
  default     = "rg-filevault-woc"
}

variable "registry_name" {
  description = "Container registry name, unique across Azure"
  type        = string
  default     = "filevaultraf2026"
}

variable "cluster_name" {
  description = "Kubernetes cluster name"
  type        = string
  default     = "aks-filevault"
}

variable "node_size" {
  description = "VM size for the node: needs at least 2 vCPUs and 4 GB, and must not be Arm-based"
  type        = string
  default     = "Standard_D2s_v5"
}

variable "node_count" {
  description = "Number of nodes in the cluster"
  type        = number
  default     = 1
}

variable "app_location" {
  description = "Azure region for App Service, in case UK South has no room"
  type        = string
  default     = "uksouth"
}

variable "web_app_name" {
  description = "Web app name, unique across Azure"
  type        = string
  default     = "app-filevault-raf2026"
}

variable "key_vault_name" {
  description = "Key vault name, unique across Azure"
  type        = string
  default     = "kv-filevault-raf2026"
}

variable "storage_account_name" {
  description = "Existing storage account that holds the uploaded files"
  type        = string
  default     = "filevaultraf2026"
}

variable "storage_container_name" {
  description = "Blob container inside the storage account"
  type        = string
  default     = "filevault"
}

# These two have no default: set them in terraform.tfvars, which Git ignores

variable "my_ip" {
  description = "Your public IP address, the only one allowed to open the site"
  type        = string
}

variable "github_repo" {
  description = "Repo in GitHub's token format: repo:OWNER@OWNER_ID/REPO@REPO_ID"
  type        = string

  validation {
    condition     = can(regex("^repo:[^@/]+@[0-9]+/[^@/]+@[0-9]+$", var.github_repo))
    error_message = "Must look like repo:OWNER@OWNER_ID/REPO@REPO_ID."
  }
}
