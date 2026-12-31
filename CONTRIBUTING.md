# Contributing

Thanks for looking. Proven Paths is a personal reference platform, but issues and pull requests are welcome.

1. **Open an issue first** for anything bigger than a fix, so we agree on the problem before the code.
2. **One-way doors need an ADR.** If a change is hard to reverse (a CIDR plan, a module interface, an account model), add a record in `docs/adr/` with the next number: context, options, decision, consequences, and what would change your mind.
3. **Pull request checklist** (also in the PR template):
   - Tools come from `.tool-versions`: `make tools` once, then `pre-commit install`.
   - `make ci` passes (fmt, validate, plan-only tests, tflint, checkov, terraform-docs). A checkov skip needs its reason on the resource (`#checkov:skip=ID:why`).
   - Variable and output descriptions are the module's documentation: write them for a reader, then run `make docs`. Don't edit between the `TF_DOCS` markers by hand.
   - New logic in a module comes with a `tests/*.tftest.hcl` case.
   - Nothing account-specific in any file: no account IDs, ARNs, resource IDs or real IP plans.
   - Experiments keep a cost note and stay destroyable the same day.
4. **Commits** follow [Conventional Commits](https://www.conventionalcommits.org/), scoped by path: `fix(network/vpc): …`, `docs(adr): …`.

By contributing, you agree that your code is licensed under Apache-2.0 and your documentation under CC BY 4.0.
