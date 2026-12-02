output "id" {
  description = "ID of the storage account."
  value       = azurerm_storage_account.storageaccount.id
}

output "name" {
  description = "Name of the storage account."
  value       = azurerm_storage_account.storageaccount.name
}
