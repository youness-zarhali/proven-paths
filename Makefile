#########################################
# Same commands locally and in CI
#########################################

TF_DIRS   := $(sort $(dir $(wildcard modules/*/*/versions.tf experiments/*/providers.tf)))
TEST_DIRS := $(sort $(patsubst %/tests/,%/,$(dir $(wildcard modules/*/*/tests/*.tftest.hcl experiments/*/tests/*.tftest.hcl))))

.PHONY: tools ci fmt fmt-check validate test lint scan docs docs-check tg-fmt-check tg-validate

# Tool versions come from .tool-versions (asdf, or mise which reads the same file).
tools:
	cut -d" " -f1 .tool-versions | xargs -n1 asdf plugin add 2>/dev/null || true
	asdf install

ci: fmt-check validate test lint scan docs-check tg-fmt-check tg-validate

fmt:
	terraform fmt -recursive

fmt-check:
	terraform fmt -recursive -check

validate:
	@for d in $(TF_DIRS); do \
		echo "==> validate $$d"; \
		terraform -chdir=$$d init -backend=false -input=false >/dev/null && terraform -chdir=$$d validate || exit 1; \
	done

test:
	@for d in $(TEST_DIRS); do \
		echo "==> test $$d"; \
		terraform -chdir=$$d init -backend=false -input=false >/dev/null && terraform -chdir=$$d test || exit 1; \
	done

lint:
	tflint --init >/dev/null && tflint --recursive

scan:
	checkov -d . --framework terraform --quiet --compact

# The reference part of each README (between the TF_DOCS markers) is generated from the code.
docs:
	@for d in $(TF_DIRS); do terraform-docs -c .terraform-docs.yml $$d >/dev/null || exit 1; done

docs-check:
	@for d in $(TF_DIRS); do \
		terraform-docs -c .terraform-docs.yml --output-check $$d >/dev/null 2>&1 || { echo "$${d}README.md is out of date: run make docs"; exit 1; }; \
	done

####### Terragrunt (live/) #######
# Offline: no backend, no AWS credentials, dependencies answered by their mock_outputs.
TG_OFFLINE := PROVEN_PATHS_OFFLINE=true PROVEN_PATHS_STATE_BUCKET=offline TG_NO_AUTO_INIT=true TG_PROVIDER_CACHE=true TG_NON_INTERACTIVE=true

tg-fmt-check:
	terragrunt hcl format --check

tg-validate:
	$(TG_OFFLINE) terragrunt hcl validate
	cd live && $(TG_OFFLINE) terragrunt run --all -- init -backend=false -input=false >/dev/null
	cd live && $(TG_OFFLINE) terragrunt run --all -- validate
