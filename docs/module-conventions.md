# Module conventions

How every module in this library is laid out, versioned and tested.

## Layout

```
modules/<cloud>/<name>/
├── main.tf
├── variables.tf
├── outputs.tf
├── versions.tf          # required_version and required_providers, no provider blocks
├── README.md            # terraform-docs section between the BEGIN/END_TF_DOCS markers
├── CHANGELOG.md         # written by release-please
└── tests/
    ├── <name>.mock.tftest.hcl    # mock_provider, plan mode; runs on every PR
    └── <name>.apply.tftest.hcl   # deploys and destroys real resources; run in a live sandbox
examples/<cloud>-<name>/          # runnable usage; calls the module by local path so it always matches the code
```

## Versions

- Terraform `>= 1.17`
- AWS provider `~> 6.0`, azurerm `~> 5.0`
- Modules never configure a provider; the caller does.

## Inputs every module takes

- `tags` (map of strings), merged into every resource that supports tags.
- Azure modules take an existing `resource_group_name` and never create a resource group.
- Anything that costs money beyond the minimum (NAT gateways, for example) is an input that defaults to off.

## Naming

- S3 buckets start with `finch-`, and IAM roles a module creates for flow logs contain `flow-logs`. The sandbox apply role is scoped to those names.
- Smallest sizes by default.

## Versioning and releases

- Each module is released on its own with semver tags in the form `<cloud>-<name>-vX.Y.Z`, for example `aws-network-v1.0.0`.
- release-please opens a release pull request per module from Conventional Commit messages (`feat:`, `fix:`, `feat!:`), scoped by path.
- 0.x releases until the library's first stable release, then `1.0.0` for every module.
- Callers pin a tag: `source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/aws/network?ref=aws-network-v1.0.0"`.

## Checks

Regenerate a module README with `terraform-docs --config=.terraform-docs.yml modules/<cloud>/<name>`.

`scripts/check-modules.sh` runs locally and in CI on every pull request: `terraform fmt`, `terraform validate`, tflint (with the AWS and azurerm rulesets), the mocked `terraform test` files, a terraform-docs check, and Checkov. A Checkov finding is fixed, or skipped in the code with a comment that says why.

## Apply-mode tests

Files named `tests/<name>.apply.tftest.hcl` deploy the module into the live sandbox, check what the cloud returned, and destroy everything at the end of the file. They never run on pull requests. Only one sandbox (AWS or Azure) can be live at a time, so they run one cloud per session:

- AWS: run the `apply-tests-aws` workflow by hand on `main` (it signs in with the sandbox apply role and skips once `SANDBOX_EXPIRES` has passed), or run `scripts/apply-tests.sh aws` locally with the sandbox credentials.
- Azure: run `scripts/apply-tests.sh azure` locally after `az login`, with `ARM_SUBSCRIPTION_ID` and `TF_VAR_resource_group_name` set. The sandbox's GitHub identity can't be granted roles, so there is no Azure workflow.

Names the tests create follow the sandbox apply role's scope: S3 buckets start with `finch-`, flow-log roles contain `flow-logs`. Budget modules have no apply-mode tests, because the sandbox has no budgets.
