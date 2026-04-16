variable "subscription_id" {
  description = "The Azure subscription ID to deploy into."
  type        = string
}

variable "location" {
  description = "Azure region for the resource group."
  type        = string
  default     = "westeurope"
}

variable "resource_group_name" {
  description = "Name of the resource group to create."
  type        = string
  default     = "rg-terraform-demo"
}
