# live: the platform's environments, with Terragrunt

How Proven Paths would run its modules for real, as opposed to the short-lived labs in `experiments/`. Decision: [ADR 0100](../docs/adr/0100-terragrunt-explicit-units.md).

```
live/
├── root.hcl            # S3 backend (native locking), provider, default tags: included by every unit
├── common.hcl          # project-wide tags
├── ip-plan.hcl         # environment blocks + VPC indexes (ADR 0001): the only place a VPC gets its range
└── lab/                # account
    ├── account.hcl
    └── eu-west-3/      # region
        ├── region.hcl
        ├── prod/       # environment: env.hcl + one folder per unit
        │   ├── vpc-app/  vpc-data/  peering-app-data/  security-groups-app/
        ├── nonprod/
        └── shared/
```

A unit says what is deployed where; the shared logic lives in [`units/`](../units):

```hcl
# live/lab/eu-west-3/prod/vpc-data/terragrunt.hcl
include "root" { path = find_in_parent_folders("root.hcl") }
include "unit" { path = "${get_repo_root()}/units/standard-vpc.hcl" }

inputs = { name = "data" }   # CIDR from ip-plan.hcl, AZs from region.hcl, env from env.hcl
```

## Validate (offline, free)

```bash
make tg-validate        # hcl validate + terraform validate of every unit, mocks for dependencies, no AWS
```

## Plan against AWS

Plans are read-only, but the first run creates the state bucket (a few cents a month).

```bash
export PROVEN_PATHS_STATE_BUCKET=proven-paths-tfstate-<account-id>-eu-west-3   # never committed
export AWS_PROFILE=<your-lab-profile>
cd live/lab/eu-west-3/prod
terragrunt run --all plan --backend-bootstrap
```

Applies are a human decision: run `terragrunt run --all apply` yourself, one environment at a time. CI never applies.

## Cost

Everything here is free in the lab: VPCs, subnets, route tables, peering, security groups. `nat_layout = "none"` in every `env.hcl`; NAT gateways are measured in experiments, not left running. The S3 state bucket is the only billed item.

## Adding things

| To add | Do this |
| --- | --- |
| A VPC | an index in `ip-plan.hcl`, then a unit folder that includes `units/standard-vpc.hcl` |
| An environment | a folder with `env.hcl` and its unit folders |
| A region or an account | a folder with `region.hcl` or `account.hcl` |
| A component | a module, a `units/<name>.hcl`, a unit folder per environment |
