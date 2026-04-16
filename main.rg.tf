resource "azurerm_resource_group" "demo" {
  name     = var.resource_group_name
  location = var.location


#Optional tags, not needed for base deployment
  tags = {
    environment = "demo"
    managed_by  = "terraform"
  }
}
