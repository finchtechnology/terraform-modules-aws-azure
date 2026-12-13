# Example: azure/secure-storage

Deploys the secure storage module with one private `reports` container into an existing resource group. The account has no public endpoint and no account keys, so this shows the settings, not uploads; to upload from your machine, add your public IP to `allowed_ip_ranges` and give yourself the Storage Blob Data Contributor role.

```bash
az login
export ARM_SUBSCRIPTION_ID="$(az account show --query id --output tsv)"
cd examples/azure-secure-storage
terraform init
terraform apply -var="resource_group_name=<the sandbox resource group>"
terraform destroy -var="resource_group_name=<the sandbox resource group>"
```

Cost: an empty Standard LRS account costs nothing. Storage and transactions are billed as used, which is a fraction of a cent for a few test blobs.
