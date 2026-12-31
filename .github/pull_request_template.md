## What and why

<!-- The problem this solves, and the decision or experiment it relates to. -->

## Checklist

- [ ] `make ci` passes locally (fmt, validate, plan-only tests, tflint, checkov, terraform-docs, Terragrunt validate)
- [ ] **One-way door?** (CIDR plan, breaking module interface, state move, account model, removed guardrail) → an ADR is added or superseded in `docs/adr/`, with a row in the README's Decisions table
- [ ] New module logic has a `tests/*.tftest.hcl` case; descriptions are written for a reader (`make docs`)
- [ ] New or changed experiment: cost note in its README, measured numbers in `results.md`, destroyed the same day
- [ ] Nothing account-specific: no account IDs, ARNs, resource IDs or real IP plans
