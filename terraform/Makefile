.PHONY: help init plan apply destroy output ssh-list clean validate

help: ## Show this help message
	@echo "Available commands:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'

init: ## Initialize Terraform
	terraform init

validate: ## Validate Terraform configuration
	terraform validate

plan: ## Show what Terraform will do
	terraform plan

apply: ## Create/update VMs
	terraform apply

apply-auto: ## Create/update VMs without confirmation
	terraform apply -auto-approve

destroy: ## Destroy all VMs
	terraform destroy

destroy-auto: ## Destroy all VMs without confirmation (DANGEROUS)
	terraform destroy -auto-approve

output: ## Show all outputs
	terraform output

ssh-list: ## Show SSH connection commands
	@terraform output -json ssh_connection_commands | jq -r '.[]'

vm-summary: ## Show VM summary
	@terraform output -json vm_summary | jq '.'

clean: ## Clean Terraform files
	rm -rf .terraform .terraform.lock.hcl terraform.tfstate terraform.tfstate.backup

refresh: ## Refresh state and show IPs
	terraform refresh
	@echo "\nVM IP Addresses:"
	@terraform output vm_ip_addresses
