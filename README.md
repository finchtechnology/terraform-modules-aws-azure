# terraform-modules-aws-azure

A small, tested, versioned Terraform module library for AWS and Azure. Its sister repo, [infra-pipelines](https://github.com/finchtechnology/infra-pipelines), deploys these modules with plan on pull request and approved apply on merge. The write-up is on our site: [Modules and pipelines](https://finchtechsolutions.com/modules-and-pipelines).

## Problem

> "Every environment is a little different, and changes go straight into the console with no review."

Teams copy Terraform between projects, each copy drifts, and nobody knows which version of "the network" a given environment runs. A fix in one place never reaches the others.

## Architecture

```mermaid
flowchart LR
    pr[Pull request] --> checks[fmt, validate, tflint,<br/>Checkov, mocked tests, docs]
    checks --> main[main]
    main --> rp[release-please<br/>one release PR per module]
    rp --> tags[Tags per module<br/>aws-network-v1.0.0]
    tags --> callers[Callers pin a tag<br/>infra-pipelines live stacks]
    callers --> aws[AWS]
    callers --> azure[Azure]
    sandbox[Live sandbox] -. apply-mode tests .-> main
```

## What it does

Six modules, cheap resources only, each released on its own at `1.0.0`:

| Module | What it builds | Tests |
| --- | --- | --- |
| [`aws/network`](modules/aws/network) | VPC, subnets across two or three zones, optional NAT gateway (off by default), flow logs to CloudWatch, a locked-down default security group | Mocked + apply |
| [`azure/network`](modules/azure/network) | VNet in an existing resource group, subnets with their own NSGs and no default outbound access, internet SSH and RDP refused at plan time, optional NAT gateway (off by default) | Mocked + apply |
| [`aws/secure-bucket`](modules/aws/secure-bucket) | Encrypted, versioned, private S3 bucket with a TLS-only policy and required tags | Mocked + apply |
| [`azure/secure-storage`](modules/azure/secure-storage) | Encrypted, versioned storage account with no public endpoint by default, Entra ID access only (account keys off), and required tags | Mocked + apply |
| [`aws/budget`](modules/aws/budget) | Cost budget (monthly by default) with actual and forecast email alerts | Mocked |
| [`azure/budget`](modules/azure/budget) | Resource group cost budget with actual and forecast email alerts | Mocked |

Each module has a runnable example in [`examples/`](examples), a terraform-docs generated README, and a changelog. Use one by pinning its tag:

```hcl
module "network" {
  source = "git::https://github.com/finchtechnology/terraform-modules-aws-azure.git//modules/aws/network?ref=aws-network-v1.0.0"

  name = "demo"
  tags = { environment = "sandbox", managed_by = "terraform" }
}
```

## Key decisions

1. **One version per module.** release-please tags each module on its own (`aws-network-v1.0.0`) with its own changelog, so a change to one module never forces an upgrade of another.
2. **Tests that need no cloud run on every pull request.** Every module ships mocked `terraform test` files (`mock_provider`, plan mode, no credentials). Apply-mode tests deploy real resources into a live sandbox, check what the cloud returned, and destroy them.
3. **Safe and cheap by default, switchable by input.** Encryption, private access and required tags are on; NAT gateways and anything else that costs money are inputs that default to off. Rules that open SSH or RDP to the internet fail at plan time.
4. **Modules never configure a provider or create a resource group.** The caller owns credentials, regions and the resource group, so the same module works in any account or subscription.
5. **No account IDs in names.** Modules take globally unique names (S3 buckets, storage accounts) as inputs, and the examples and tests build them with a random suffix, so nothing in a name or tag identifies the account it runs in.

Layout, versions and naming rules are in [docs/module-conventions.md](docs/module-conventions.md).

## How to run it

Checks, the same set CI runs on every pull request:

```bash
scripts/check-modules.sh   # fmt, validate, tflint, mocked tests, terraform-docs, Checkov
```

Apply-mode tests, one cloud per session in a live sandbox:

```bash
scripts/apply-tests.sh aws     # with sandbox AWS credentials, or run the apply-tests-aws workflow on main
scripts/apply-tests.sh azure   # after az login, with ARM_SUBSCRIPTION_ID and TF_VAR_resource_group_name set
```

The `apply-tests-aws` workflow signs in over OIDC with an apply role trusted by `main` (repo variable `AWS_ROLE_ARN`) and runs only before `SANDBOX_EXPIRES`. How to set up that trust is in [infra-pipelines/docs/oidc-setup.md](https://github.com/finchtechnology/infra-pipelines/blob/main/docs/oidc-setup.md).

To try a module on its own, run `terraform init` and `terraform apply` in its folder under [`examples/`](examples).

## Cost and teardown

The defaults cost close to nothing: no NAT gateways, LRS storage, and budgets are free. Apply-mode tests destroy what they create at the end of each test file. The examples are torn down with `terraform destroy`, and the sandboxes they were built in are deleted after four hours.

## Status

Reference implementation, built in a sandbox. All six modules are released at `1.0.0` and follow semantic versioning from here.

---

Built in a sandbox. Want this in your environment? Finch delivers it as a fixed-scope project. [finchtechsolutions.com](https://finchtechsolutions.com)
