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
