output "storage_account_id" {
  description = "Storage account resource ID."
  value       = azurerm_storage_account.this.id
}

output "storage_account_name" {
  description = "Storage account name."
  value       = azurerm_storage_account.this.name
}

output "primary_blob_endpoint" {
  description = "Blob service endpoint."
  value       = azurerm_storage_account.this.primary_blob_endpoint
}

output "container_ids" {
  description = "Container resource IDs, keyed by container name."
  value       = { for k, c in azurerm_storage_container.this : k => c.id }
}

output "public_network_access_enabled" {
  description = "Whether the account has a public endpoint (true only when an allow list is set)."
  value       = local.public_network_access_enabled
}
