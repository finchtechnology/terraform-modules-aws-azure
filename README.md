# terraform-modules-aws-azure

A small, tested, versioned Terraform module library for AWS and Azure.

> Work in progress: modules are being added one at a time. This README is filled in as they land.

## Problem

> "Every environment is a little different, and changes go straight into the console with no review."

## Architecture

```mermaid
flowchart LR
    mod[Module library] -->|versioned tag per module| pipe[infra-pipelines]
    pipe -->|PR: plan comment| pr[Pull request]
    pr -->|approval| apply[Apply]
    apply --> aws[AWS]
    apply --> azure[Azure]
```

## What it does

Modules (cheap resources only); the ones not marked available are planned:

| Module | What it builds |
| --- | --- |
| [`aws/network`](modules/aws/network) | VPC, subnets across AZs, optional NAT (off by default), flow logs. Available |
| [`azure/network`](modules/azure/network) | VNet, subnets, NSGs, optional NAT gateway (off by default), in an existing resource group. Available |
| [`aws/secure-bucket`](modules/aws/secure-bucket) | Encrypted, versioned, private S3 bucket with a TLS-only policy and required tags. Available |
| [`azure/secure-storage`](modules/azure/secure-storage) | Encrypted, versioned storage account with no public endpoint by default, Entra ID access only, and required tags. Available |
| [`aws/budget`](modules/aws/budget), [`azure/budget`](modules/azure/budget) | Cost budget with actual and forecast email alerts. Available (plan-tested only: the sandbox has no budgets) |

## Key decisions

1. **One tag per module.** Callers pin each module on its own (`aws-network-v1.0.0`), so a change to one module never forces an upgrade of another.
2. **Tests that need no cloud on every PR.** Mocked `terraform test` runs on every pull request; apply-mode tests that deploy and destroy real resources run in a live sandbox.
3. **Opinionated defaults with variables, not forks.** Costly options default to off.

See [docs/module-conventions.md](docs/module-conventions.md) for layout, versions and checks.

## How to run it

```bash
scripts/check-modules.sh        # fmt, validate, tflint, mocked tests, terraform-docs, Checkov
```

## Cost and teardown

Modules are tested in short-lived sandboxes and destroyed at the end of each session.

## Status

Reference implementation, built in a sandbox.

---

Built in a sandbox. Want this in your environment? Finch delivers it as a fixed-scope project. [finchtechsolutions.com](https://finchtechsolutions.com)
