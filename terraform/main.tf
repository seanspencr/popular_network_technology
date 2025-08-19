terraform {
  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
    version = "4.35.0" }
  }
}

provider "azurerm" {
  # Configuration options
  features {

  }
  subscription_id = var.subscription_id
}

# rg = resource group
# azurerm_resource_group = jenisnya
# rg = aliasnya
# name = terserah
resource "azurerm_resource_group" "rg" {
  name     = "trainingpnt-rg"
  location = "South East Asia"
}

resource "azurerm_virtual_network" "vnet" {
  name                = "training-pnt-vnet"
  location            = azurerm_resource_group.rg.location
  # .example diganti .rg sesuai dengan nama resource groupnya
  resource_group_name = azurerm_resource_group.rg.name

  
  # ipnya diganti soalny ktny yg pny docs itu bisa nabrak addressnya
  address_space       = ["10.0.0.0/12"]
}


resource "azurerm_subnet" "subnet" {
  name                 = "training-pnt-subnet"
  # disini diganti .example jd .rg > sesuai alias resource group
  resource_group_name  = azurerm_resource_group.rg.name
  # disini .example diganti .vnet biar sesuai alias virtual network
  virtual_network_name = azurerm_virtual_network.vnet.name
  
  # ipnya diganti soalny ktny yg pny docs itu bisa nabrak addressnya
  address_prefixes     = ["10.10.0.0/16"]
}

# azure container service (sama kyk dockerhub tp khusus untuk env azure)
resource "azurerm_container_registry" "acr" {
  name                = var.docker_registry_name
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  sku                 = "Standard"
}

#aks = azure kubernetes service
# orchestrator buat container
resource "azurerm_kubernetes_cluster" "aks" {
  name                = "training-pnt-aks"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  dns_prefix          = "training-pnt-aks"

  default_node_pool {
    name       = "default"
    node_count = 1
    # diganti jg krn ktnya error klo ikut dokum
    vm_size    = "Standard_D2s_v3"
    type = "VirtualMachineScaleSets"
    vnet_subnet_id = azurerm_subnet.subnet.id
    auto_scaling_enabled = true

    # zones, min count, max count suka2 KR
    zones = ["2", "3"]
    min_count = 1
    max_count = 1 + 2
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin = "kubenet"
    load_balancer_sku = "standard"
  }

  tags = {
    Environment = "Production"
  }
}

resource "azurerm_role_assignment" "role_asg" {
  principal_id                     = azurerm_kubernetes_cluster.aks.kubelet_identity[0].object_id
  role_definition_name             = "AcrPull"
  scope                            = azurerm_container_registry.acr.id
  skip_service_principal_aad_check = true
}

# np251qualifpnt.azurecr.io