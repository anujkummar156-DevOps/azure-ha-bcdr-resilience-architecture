output "primary_vnet_id" {
  value = azurerm_virtual_network.primary.id
}

output "lb_public_ip_id" {
  value = azurerm_public_ip.lb.id
}

output "lb_public_ip_address" {
  value = azurerm_public_ip.lb.ip_address
}

output "vmss_id" {
  value = azurerm_linux_virtual_machine_scale_set.app.id
}
