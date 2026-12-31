# Proven Paths

**Platform engineering decisions, measured before they're made.**

[![ci](https://github.com/youness-zarhali/proven-paths/actions/workflows/ci.yml/badge.svg)](https://github.com/youness-zarhali/proven-paths/actions/workflows/ci.yml)
[![Code: Apache-2.0](https://img.shields.io/badge/code-Apache--2.0-blue)](LICENSE)
[![Docs: CC BY 4.0](https://img.shields.io/badge/docs-CC%20BY%204.0-lightgrey)](docs/LICENSE)

Proven Paths is a reference for the decisions behind an AWS platform: how to size networks, where to spend on resilience, how to connect and secure workloads, how to deploy it all. Every decision is recorded as an ADR with the options, the trade-offs and what would change it, backed by an experiment that measured it on real AWS, and enforced by a tested module.

Some decisions are explained long-form in articles by [Youness Zarhali](https://github.com/youness-zarhali) (*AWS Networking, Measured*, then platform engineering topics). The repository stands on its own.

🎯 **Scope today:** networking (IP plan, NAT, security groups, peering) and how environments are deployed (Terragrunt). **Next:** Transit Gateway, endpoints, identity, delivery, observability and cost.

## 📌 Decisions

| ADR | Decision | Evidence | Revisit when |
| --- | --- | --- | --- |
| [0001](docs/adr/0001-cidr-plan.md) | Carve every VPC from a per-environment /12, as a /16 at a fixed index | [net-01](experiments/net-01-cidr-plan) | a second team or several accounts create VPCs: move the plan into IPAM pools |
| [0002](docs/adr/0002-nat-layout-per-environment.md) | One NAT gateway in dev, one per AZ (or regional) in production | [net-02](experiments/net-02-nat-layout) | partners allow-list fixed egress IPs per AZ, or more than a handful of VPCs need egress |
| [0003](docs/adr/0003-security-groups-by-reference.md) | Filter with security groups that reference each other; keep the default NACL | [net-03](experiments/net-03-nacl-outage) | an audit requires a subnet boundary that no application change can weaken |
| [0004](docs/adr/0004-vpc-peering-below-n-vpcs.md) | VPC peering for a small, stable set of VPCs (five or fewer, one Region) | [net-04](experiments/net-04-peering-transitivity) | on-premises, shared egress or central inspection arrives, or VPCs outgrow peering reviews |
| [0100](docs/adr/0100-terragrunt-explicit-units.md) | Deploy live environments with Terragrunt explicit units | — | the same units are copied into a fourth environment or a second account: move to stacks |

Every record ends with *what would change my mind*. Records are superseded, never rewritten ([ADR 0000](docs/adr/0000-record-architecture-decisions.md)).

## 🧭 What it is, and what it isn't

| It is | It isn't |
| --- | --- |
| A record of platform decisions, with their trade-offs and the conditions that would reverse them | A list of best practices without context |
| Modules that enforce those decisions, tested and organised by capability | A general-purpose module library: these modules carry this platform's opinions |
| Evidence: each decision measured on real AWS, with what it costs to reproduce | A benchmark suite: each lab is small, cheap and answers one question |
| A reference to read, fork and adapt | A landing zone to deploy as-is: it runs in one lab account and isn't hardened for production |
| Evolving: decisions are superseded as the platform grows, and the history stays | Complete: today it covers networking and environment deployment |

## 🗂️ What each part is for

| Folder | What it holds | You go there to… |
| --- | --- | --- |
| [`modules/`](modules) | Reusable building blocks, one capability each. No provider config, no state, plan-only tests. | reuse a module, or read how a decision is enforced in code |
| [`modules/compositions/`](modules/compositions) | Opinionated combinations of modules, e.g. a VPC built from the IP plan in one call | deploy a standard component without wiring modules by hand |
| [`modules/testing/`](modules/testing) | Lab-only helpers, such as private test hosts | measure things; never used by `live/` |
| [`experiments/`](experiments) | The evidence: one plain Terraform lab per decision, with its diagram, failure switches, cost note and `results.md` | reproduce the numbers behind a decision |
| [`docs/adr/`](docs/adr) | The decisions: context, options, decision, evidence, what would change my mind | understand why the platform is built this way, and when it should change |
| [`units/`](units) | The Terragrunt catalog: one shared definition per component | change how a component is deployed everywhere |
| [`live/`](live) | The environments, as Terragrunt explicit units per account, region and environment ([ADR 0100](docs/adr/0100-terragrunt-explicit-units.md)) | see how the modules run for real, with one state per unit |
| [`tools/measure/`](tools/measure) | Scripts shared by experiments: shell access to private hosts, outbound HTTPS checks | run a measurement on a test host |

Dependencies go one way: `experiments/` and `live/` call `modules/`, and modules never call back.

## 🧱 Capability map

| Capability | Module | Status |
| --- | --- | --- |
| Network | [`network/ip-plan`](modules/network/ip-plan): every CIDR from an environment block and an index | experimental, tested |
| Network | [`network/vpc`](modules/network/vpc): subnets, route tables per AZ, internet gateway, NAT layouts | experimental, tested |
| Network | [`network/vpc-peering`](modules/network/vpc-peering): connections with routes on both sides | experimental, tested |
| Network | [`network/security-groups`](modules/network/security-groups): tiers that reference each other | experimental, tested |
| Composition | [`compositions/standard-vpc`](modules/compositions/standard-vpc): the platform's standard VPC, from the IP plan, deployed by `live/` | experimental, tested |
| Testing | [`testing/probe-hosts`](modules/testing/probe-hosts): private test instances behind an Instance Connect Endpoint | experimental |

More capabilities (transit gateway, endpoints, identity, compute, delivery, observability, cost, security) arrive with the decisions that need them. A folder only appears with the first real code that needs it.

## 🧪 Experiments

The evidence behind the decisions: each one is a plain Terraform lab with failure switches, a cost note and its measured results.

| Experiment | Question | Decision |
| --- | --- | --- |
| [net-01 CIDR plan](experiments/net-01-cidr-plan) | How big should a VPC be, and how do CIDRs never overlap? | [ADR 0001](docs/adr/0001-cidr-plan.md) |
| [net-02 NAT layout](experiments/net-02-nat-layout) | One NAT gateway or one per AZ, and what happens when an AZ fails? | [ADR 0002](docs/adr/0002-nat-layout-per-environment.md) |
| [net-03 NACL outage](experiments/net-03-nacl-outage) | When are NACLs worth it, and what should security groups reference? | [ADR 0003](docs/adr/0003-security-groups-by-reference.md) |
| [net-04 peering transitivity](experiments/net-04-peering-transitivity) | Why can't A reach C through B, and what does peering cost in latency? | [ADR 0004](docs/adr/0004-vpc-peering-below-n-vpcs.md) |

Each experiment README names its article. Every experiment states its cost, uses pings and free AWS features unless it says otherwise, and is destroyed the same day.

## 🚀 Quick start

Tool versions are pinned in [`.tool-versions`](.tool-versions) for [asdf](https://asdf-vm.com) or mise. You also need the AWS CLI v2 and an AWS account you're allowed to experiment in.

```bash
make tools                                # install the pinned tools
pre-commit install                        # optional: fmt, tflint, terraform-docs, checkov and gitleaks before each commit
make ci                                   # fmt, validate, plan-only tests, tflint, checkov, docs: no AWS calls

cd experiments/net-01-cidr-plan                 # free: VPCs, subnets and route tables only
cp terraform.tfvars.example terraform.tfvars   # set lab_tags; change the ranges if 10.0.0.0/8 collides
terraform init && terraform test && terraform plan
terraform apply && terraform destroy
```

## 🌍 Environments

[`live/`](live) runs the same modules the way a platform team would: Terragrunt explicit units, one state per unit, dependencies instead of hard-coded IDs. `make tg-validate` checks every unit offline. Experiments stay plain Terraform, so nobody needs Terragrunt to reproduce a measurement.

## 📐 Conventions

- Terraform >= 1.6 in every module, AWS provider 6.x, Region eu-west-3 by default.
- Typed `object` inputs with `validation`, `for_each` over maps, structured outputs.
- Plan-only tests with a mocked provider, so CI never needs AWS credentials.
- Inputs, outputs and resources in each README are generated by [terraform-docs](https://terraform-docs.io) from the code (`make docs`); CI fails when they drift.
- Lock files are committed for root modules (experiments, live units), not for reusable modules.
- Every checkov skip carries its reason on the resource.
- Renovate updates the tools, the SHA-pinned actions, the pre-commit hooks and the AWS provider every Monday; major upgrades wait for approval.
- Conventional Commits, scoped by path: `feat(network/vpc): …`.
- Nothing account-specific is ever committed: no account IDs, ARNs, resource IDs or real IP plans.

## 📄 Licence

Code is licensed under [Apache-2.0](LICENSE). Documentation (ADRs, READMEs) and diagrams are licensed under [CC BY 4.0](docs/LICENSE).
