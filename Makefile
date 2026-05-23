.PHONY: help init plan apply destroy validate fmt lint clean cost docs

ENV ?= dev
TF_DIR = environments/$(ENV)

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

init: ## Initialize Terraform (ENV=dev|prod)
	cd $(TF_DIR) && terraform init

plan: ## Plan infrastructure changes (ENV=dev|prod)
	cd $(TF_DIR) && terraform plan -out=tfplan

apply: ## Apply infrastructure changes (ENV=dev|prod)
	cd $(TF_DIR) && terraform apply tfplan

destroy: ## Destroy infrastructure (ENV=dev|prod)
	cd $(TF_DIR) && terraform destroy

validate: ## Validate Terraform configuration
	@for dir in environments/dev environments/prod; do \
		echo "Validating $$dir..."; \
		cd $$dir && terraform validate && cd ../..; \
	done

fmt: ## Format Terraform files
	terraform fmt -recursive

lint: ## Run tflint on all modules
	@for dir in $$(find modules -type d -maxdepth 1 -mindepth 1); do \
		echo "Linting $$dir..."; \
		cd $$dir && tflint && cd ../..; \
	done

clean: ## Remove generated files
	find . -name "*.tfplan" -delete
	find . -name ".terraform" -type d -exec rm -rf {} + 2>/dev/null || true

cost: ## Estimate costs with infracost (requires infracost CLI)
	infracost breakdown --path $(TF_DIR)

docs: ## Generate module documentation
	@for dir in $$(find modules -type d -maxdepth 1 -mindepth 1); do \
		echo "Generating docs for $$dir..."; \
		terraform-docs markdown table $$dir > $$dir/README.md; \
	done
