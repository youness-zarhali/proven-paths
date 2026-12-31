# 0100: Deploy live environments with Terragrunt explicit units

- **Status:** accepted
- **Date:** 2026-12-29

Cross-cutting decisions start at 0100, so ADR-00N keeps matching part N of the networking series.

## Context

Experiments are short-lived root modules: apply, measure, destroy. Real environments are different: they live for months, share remote state, depend on each other (a peering needs two VPCs), and repeat the same components per environment and, later, per account. Plain Terraform repeats the backend and provider blocks in every root module and passes IDs between stacks by hand.

## Options

1. Plain Terraform root modules per stack, with `terraform_remote_state` between them.
2. **Terragrunt with explicit unit folders** (`live/<account>/<region>/<env>/<unit>/terragrunt.hcl`) that include a shared catalog (`units/*.hcl`).
3. Terragrunt stacks (`terragrunt.stack.hcl`) that generate the units from blueprints.

## Decision

- `live/` uses Terragrunt with explicit units. Settings inherit down the tree (`common.hcl` → `account.hcl` → `region.hcl` → `env.hcl`), `root.hcl` writes the S3 backend (native locking) and the provider once, and `ip-plan.hcl` is the only place a VPC gets its range.
- Each unit is one state file and one blast radius; dependencies replace hard-coded IDs.
- `units/*.hcl` holds the shared definition of each component, so a live unit only says what is deployed where.
- `experiments/` stays plain Terraform: one command for a reader, no Terragrunt required.
- No account ID is committed: the state bucket and roles come from environment variables. `live/` only holds free resources in the lab account.

## Consequences

- Every deployed component is visible as a folder in Git, and a change to prod is a diff in a prod folder.
- Some repetition: the same short unit files exist per environment.
- CI validates every unit offline (mocks, no backend, no credentials); plans and applies stay manual.

## What would change my mind

- The same set of units copied into a fourth environment or a second account: move to Terragrunt stacks, reusing the same `units/` catalog.
