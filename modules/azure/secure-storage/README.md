# azure/secure-storage

A StorageV2 account in an existing resource group with the safe settings on from the start: no public endpoint unless you list IPs or subnets (and then the firewall still denies everything else), no anonymous blob access, Microsoft Entra ID sign-in only (account keys and SAS off by default), HTTPS with TLS 1.2 or later, infrastructure (double) encryption, blob versioning and soft delete for blobs and containers, private containers, and required tags.

## Usage

```hcl
module "storage" {
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/azure/secure-storage?ref=azure-secure-storage-v1.0.0"

  storage_account_name = "finchdemoreports"
  resource_group_name  = "rg-demo"
  containers           = ["reports"]

  tags = {
    environment = "sandbox"
    managed_by  = "Terraform"
  }
}
```

A runnable example is in [examples/azure-secure-storage](../../../examples/azure-secure-storage).

Pin a release tag. From `azure-secure-storage-v1.0.0` the module follows semantic versioning: a change that breaks existing callers (a renamed or removed input or output, or a change that replaces resources) bumps the major version, and the [changelog](CHANGELOG.md) says what changed.

## Design notes

- Public network access follows the allow lists: with `allowed_ip_ranges` and `allowed_subnet_ids` both empty (the default), the account has no public endpoint. Reach it from a VNet with a subnet in `allowed_subnet_ids` (give the subnet the `Microsoft.Storage` service endpoint in `azure/network`) or add a private endpoint outside this module.
- Account keys are off, so data access needs an Entra ID role such as Storage Blob Data Contributor. Set `storage_use_azuread = true` in the caller's `azurerm` provider block so Terraform uses Entra ID too. Turning `shared_access_key_enabled` on also adds a SAS expiry policy of one hour.
- `tags` must include every key in `required_tag_keys` (default `environment` and `managed_by`).
- LRS is the default to keep cost low; `replication_type` takes ZRS, GRS, RAGRS, GZRS or RAGZRS.
- The provider is configured by the caller; this module has no provider block.

## Tests

```bash
terraform -chdir=modules/azure/secure-storage test -filter=tests/secure-storage.mock.tftest.hcl
```

The mocked tests need no Azure credentials and run on every pull request.

The apply-mode tests deploy into a live sandbox resource group and destroy what they create. Run them locally after `az login`:

```bash
ARM_SUBSCRIPTION_ID=... TF_VAR_resource_group_name=... scripts/apply-tests.sh azure modules/azure/secure-storage
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.17 |
| azurerm | ~> 5.0 |

## Providers

| Name | Version |
|------|---------|
| azurerm | ~> 5.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [azurerm_storage_account.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_account) | resource |
| [azurerm_storage_container.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/storage_container) | resource |
| [azurerm_resource_group.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/data-sources/resource_group) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| allowed\_ip\_ranges | Public IPs or CIDR ranges (for example your office) allowed through the storage firewall. With this and allowed\_subnet\_ids both empty, public network access is off. | `list(string)` | `[]` | no |
| allowed\_subnet\_ids | Subnet IDs allowed through the storage firewall. Each subnet needs the Microsoft.Storage service endpoint (azure/network: service\_endpoints = ["Microsoft.Storage"]). | `list(string)` | `[]` | no |
| blob\_soft\_delete\_days | Days a deleted blob, and a deleted container, can be restored. | `number` | `7` | no |
| containers | Private blob containers to create. | `set(string)` | `[]` | no |
| location | Azure region (for example `eastus`). Null uses the resource group's location. | `string` | `null` | no |
| replication\_type | Replication: LRS (cheapest, one datacenter), ZRS, GRS, RAGRS, GZRS or RAGZRS. | `string` | `"LRS"` | no |
| required\_tag\_keys | Tag keys that tags must include. | `list(string)` | <pre>[<br/>  "environment",<br/>  "managed_by"<br/>]</pre> | no |
| resource\_group\_name | Name of an existing resource group to deploy into. This module never creates a resource group. | `string` | n/a | yes |
| shared\_access\_key\_enabled | Allow access with account keys and SAS tokens. Off by default, so access is by Microsoft Entra ID only. When on, SAS tokens expire after an hour. | `bool` | `false` | no |
| storage\_account\_name | Globally unique storage account name: 3 to 24 lowercase letters and digits. | `string` | n/a | yes |
| tags | Tags for every resource that supports them. Must include every key in required\_tag\_keys. | `map(string)` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| container\_ids | Container resource IDs, keyed by container name. |
| primary\_blob\_endpoint | Blob service endpoint. |
| public\_network\_access\_enabled | Whether the account has a public endpoint (true only when an allow list is set). |
| storage\_account\_id | Storage account resource ID. |
| storage\_account\_name | Storage account name. |
<!-- END_TF_DOCS -->
