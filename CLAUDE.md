# Proven Paths: operating manual for coding agents

A public reference for AWS platform decisions. Every decision follows the same chain: **ADR → experiment that measured it → module that enforces it → `live/` that runs it**. A change that breaks the chain (a module with no decision behind it, a decision with no evidence) is incomplete.

## Hard rules

| Rule | Why |
| --- | --- |
| Nothing account-specific in any file: no account IDs, ARNs, resource IDs, real IP plans, internal hostnames, employer details. Experiments use their documented ranges; raw output stays in git-ignored `results/`. | The repository is public, and Git history is forever. |
| Never run `terraform apply`/`destroy` or `terragrunt apply`. Plan, fmt, validate, test and tflint are fine. | Applying is a human decision with a cost and a blast radius. |
| Nothing billed by the hour is left running (NAT, Transit Gateway, load balancers). Every experiment has a cost note and is destroyed the same day. No paid tools. | Readers reproduce the labs on their own accounts. |
| Never push, tag or open a PR without being asked. | Publication is timed with the articles. |

## Architecture invariants

- **Dependencies go one way.** `experiments/` and `live/` call `modules/`; modules never call back, and experiments never copy module code.
- **Modules have no provider block and no state.** Typed `object`/`list(object)` inputs with `validation`, `for_each` over maps, structured outputs, `#####` section banners. Terraform >= 1.6, AWS provider 6.x, Region eu-west-3 by default.
- **Building blocks stay generic; opinions live in `modules/compositions/`** (e.g. `standard-vpc` applies the ADR 0001 subnet layout).
- **`live/ip-plan.hcl` is the only place a CIDR is chosen.** Never hard-code a range in a unit.
- **`modules/testing/` is lab-only.** `live/` never uses it.
- **`live/` holds only free resources** and reads the state bucket and roles from `PROVEN_PATHS_*` environment variables, never from Git.
- **Names describe what a thing guarantees, not a topology** that may change (`standard-vpc`, not `vpc-spoke`).

## Definition of done

| Change | Done when |
| --- | --- |
| Module logic | A plan-only test in `tests/*.tftest.hcl` (`mock_provider "aws"`); descriptions written for a reader; `make docs`; a capability-map row in `README.md` if the module is new. |
| Decision | `docs/adr/NNNN-title.md` with context, options, decision, evidence, consequences and **what would change my mind**; a row in the README's Decisions table. Never rewrite an accepted ADR: supersede it. Numbers are sequential and don't follow article parts; 0100+ is for cross-cutting delivery and tooling decisions. |
| Experiment | `experiments/net-0N-<slug>/` (N = series part): README with question, cost note and run steps, `diagram.png` + `.drawio`, failure modes as variables, `results.md` with the measured numbers, `lab_tags` (`owner`, `delete_after`) on every resource. |
| `live/` change | `make tg-validate` passes offline; once `docs/architecture/` holds the current-state diagram, update it in the same change. |
| Any change | `make ci` passes; Conventional Commits scoped by path (`feat(network/vpc): …`); one concern per commit. |

## Stop and ask a human

One-way doors need an ADR and a human decision: the CIDR plan, a breaking change to a module interface, anything that moves or renames state, the account model, removing a guardrail (a validation, a test, a checkov rule).

## Commands

```bash
make ci           # fmt, validate, plan-only tests, tflint, checkov, docs-check, Terragrunt validate: no AWS calls
make docs         # regenerate README reference sections (between the TF_DOCS markers)
make tg-validate  # every live unit offline: mocked dependencies, no backend
make lock         # refresh every provider lock file (4 platforms); run after Renovate bumps the AWS provider
```

Tool versions come from `.tool-versions` (asdf); Renovate updates them, the SHA-pinned actions, the pre-commit hooks and the providers, never by hand. Lock files are committed for root modules (experiments, live units), never for `modules/`. Every checkov skip carries its reason inline: `#checkov:skip=ID:why`, and the reason must be true.

## Known traps

- `terraform test` reads `terraform.tfvars` in the directory: pin every variable a test depends on.
- `expect_failures` can't target a child module's variable: test the module directly, or validate in the caller.
- Terragrunt reads `TG_*` environment variables as flags: project variables use `PROVEN_PATHS_*`.
- A dependency's `mock_outputs_allowed_terraform_commands` needs `providers` too, or `providers lock` fails offline.
- `<placeholders>` in descriptions disappear in the generated docs (GitHub reads them as HTML): write `{az}`.
- Files in `units/` are not named `terragrunt.hcl`, or Terragrunt treats them as units.
- Never hand-edit between the `TF_DOCS` markers: `make docs-check` fails in CI.
