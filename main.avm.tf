module "demo_rg_avm" {
  source  = "Azure/avm-res-resources-resourcegroup/azurerm"
  version = "~> 0.2.2"

  name     = "rg-terraform-demo-avm-lub"
  location = var.location

  enable_telemetry = false

  tags = {
    environment = "demo"
    managed_by  = "terraform"
  }
}
