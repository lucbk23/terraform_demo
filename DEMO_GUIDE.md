# Terraform Demo — Azure Resource Group

## Prerequisites

- Terraform CLI, Azure CLI, and VS Code installed

---

## Part 1 — Your first deployment

### Authenticate

```powershell
az login
az account set --subscription "YOUR-SUBSCRIPTION-ID-HERE"
az account show --output table
```

### Create project

```powershell
mkdir terraform-demo && cd terraform-demo
mkdir state
```

### providers.tf

```hcl
terraform {
  required_version = ">= 1.14.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}
```

- `required_version` — pins a minimum Terraform CLI version so everyone on the team runs the same thing
- `source = "hashicorp/azurerm"` — the official Azure provider maintained by HashiCorp, this is what translates your HCL into Azure API calls
- `version = "~> 4.0"` — allows `4.x` updates but not `5.0`, protects against breaking changes
- `features {}` — required by the AzureRM provider even if empty, controls opt-in provider behaviors
- `subscription_id` — explicitly sets which Azure subscription to deploy into, avoids relying on whatever `az account` happens to be set to

### backend.tf

State is stored locally for this demo. In production you'd use a remote backend (e.g. Azure Storage Account) so the team shares one state file.

```hcl
terraform {
  backend "local" {
    path = "state/terraform.tfstate"
  }
}
```

### variables.tf

Variables parameterize your config — no hardcoded values in resource definitions.

```hcl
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
```

### demo.tfvars

Your actual variable values. Replace the subscription ID with yours from the `az account show` output.

```hcl
subscription_id     = "YOUR-SUBSCRIPTION-ID-HERE"
location            = "westeurope"
resource_group_name = "rg-terraform-demo"
```

> Terraform auto-loads `terraform.tfvars`. Ours is called `demo.tfvars`, so we pass `-var-file` explicitly.

### main.tf

```hcl
resource "azurerm_resource_group" "demo" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    environment = "demo"
    managed_by  = "terraform"
  }
}
```

### outputs.tf

Outputs print values after apply — useful for passing info between modules or showing results.

```hcl
output "resource_group_id" {
  description = "The ID of the created resource group."
  value       = azurerm_resource_group.demo.id
}

output "resource_group_name" {
  description = "The name of the created resource group."
  value       = azurerm_resource_group.demo.name
}
```

### Deploy

```powershell
terraform init
terraform plan -var-file="demo.tfvars"
terraform apply -var-file="demo.tfvars"
```

### Verify

```powershell
az group show --name rg-terraform-demo --output table
terraform state list
```

---

## Part 2 — Refactor into a module

A module is just a folder with `.tf` files — variables in, resources inside, outputs out. You write the logic once and call it with different inputs.

### Create module structure

```powershell
mkdir -p modules/resource_group
```

### modules/resource_group/variables.tf

```hcl
variable "name" {
  description = "Name of the resource group."
  type        = string
}

variable "location" {
  description = "Azure region for the resource group."
  type        = string
}

variable "tags" {
  description = "Tags to apply to the resource group."
  type        = map(string)
  default     = {}
}
```

### modules/resource_group/main.tf

```hcl
resource "azurerm_resource_group" "this" {
  name     = var.name
  location = var.location
  tags     = var.tags
}
```

### modules/resource_group/outputs.tf

```hcl
output "id" {
  description = "The ID of the resource group."
  value       = azurerm_resource_group.this.id
}

output "name" {
  description = "The name of the resource group."
  value       = azurerm_resource_group.this.name
}
```

### Update root main.tf

Replace the contents — instead of defining a resource directly, we call the module:

```hcl
module "demo_rg" {
  source = "./modules/resource_group"

  name     = var.resource_group_name
  location = var.location

  tags = {
    environment = "demo"
    managed_by  = "terraform"
  }
}
```

### Update root outputs.tf

References change from `azurerm_resource_group.demo` to `module.demo_rg`:

```hcl
output "resource_group_id" {
  description = "The ID of the created resource group."
  value       = module.demo_rg.id
}

output "resource_group_name" {
  description = "The name of the created resource group."
  value       = module.demo_rg.name
}
```

### Deploy

```powershell
terraform init
terraform plan -var-file="demo.tfvars"
terraform apply -var-file="demo.tfvars"
```

> The plan will show a destroy + create — that's expected. The resource address changed from `azurerm_resource_group.demo` to `module.demo_rg.azurerm_resource_group.this`. In production you'd use `terraform state mv` to avoid the recreate.

### Clean up

```powershell
terraform destroy -var-file="demo.tfvars"
```

---

## Part 3 — Azure Verified Modules (AVM)

Instead of writing your own modules, you can use Microsoft's production-ready **Azure Verified Modules** from the Terraform Registry. Same result, less code to maintain.

### Create main.avm.tf

```hcl
module "demo_rg_avm" {
  source  = "Azure/avm-res-resources-resourcegroup/azurerm"
  version = "~> 0.2"

  name     = var.resource_group_name
  location = var.location

  enable_telemetry = false

  tags = {
    environment = "demo"
    managed_by  = "terraform"
  }
}
```

The key difference: `source` points to the Terraform Registry instead of a local folder. Terraform downloads the module during `init`.

### Update root outputs.tf

```hcl
output "resource_group_id" {
  description = "The ID of the created resource group."
  value       = module.demo_rg_avm.resource_group_id
}

output "resource_group_name" {
  description = "The name of the created resource group."
  value       = module.demo_rg_avm.name
}
```

### Deploy

```powershell
terraform init
terraform plan -var-file="demo.tfvars"
terraform apply -var-file="demo.tfvars"
```

### Clean up

```powershell
terraform destroy -var-file="demo.tfvars"
```

Browse all available AVM modules: [azure.github.io/Azure-Verified-Modules](https://azure.github.io/Azure-Verified-Modules/)
