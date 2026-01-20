.PHONY: help validate upload deploy delete status outputs lint init

ENV ?= dev
STACK_NAME ?= ecs-service-$(ENV)
S3_BUCKET ?=
S3_PREFIX ?= templates/nested

help: ## Show help
	@echo "Usage: make <target> [ENV=dev|prod] [S3_BUCKET=bucket]"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-15s %s\n", $$1, $$2}'

init: ## Initialize (make scripts executable)
	@chmod +x scripts/*.sh
	@pip install cfn-lint 2>/dev/null || pip3 install cfn-lint 2>/dev/null || true
	@echo "Ready! Run 'make help' for commands."

validate: ## Validate all templates
	@./scripts/validate.sh

lint: ## Run cfn-lint
	@cfn-lint templates/master.yaml templates/nested/*.yaml

upload: ## Upload templates to S3 (requires S3_BUCKET)
ifndef S3_BUCKET
	$(error S3_BUCKET required. Usage: make upload S3_BUCKET=my-bucket)
endif
	@./scripts/upload-templates.sh $(S3_BUCKET) $(S3_PREFIX)

deploy: validate ## Deploy stack
	@./scripts/deploy.sh $(ENV) $(STACK_NAME)

deploy-dev: ## Deploy to dev
	@$(MAKE) deploy ENV=dev

deploy-prod: ## Deploy to prod (with confirmation)
	@echo "WARNING: Deploying to PRODUCTION"
	@read -p "Continue? (yes/no): " c && [ "$$c" = "yes" ]
	@$(MAKE) deploy ENV=prod

delete: ## Delete stack
	@./scripts/cleanup.sh $(STACK_NAME)

delete-force: ## Delete stack (no confirmation)
	@./scripts/cleanup.sh $(STACK_NAME) --force

status: ## Show stack status
	@aws cloudformation describe-stacks --stack-name $(STACK_NAME) \
		--query 'Stacks[0].{Status:StackStatus,Created:CreationTime}' --output table 2>/dev/null || echo "Stack not found"

outputs: ## Show stack outputs
	@aws cloudformation describe-stacks --stack-name $(STACK_NAME) \
		--query 'Stacks[0].Outputs[*].[OutputKey,OutputValue]' --output table 2>/dev/null || echo "Stack not found"

events: ## Show recent events
	@aws cloudformation describe-stack-events --stack-name $(STACK_NAME) \
		--query 'StackEvents[:10].[Timestamp,LogicalResourceId,ResourceStatus]' --output table 2>/dev/null || echo "Stack not found"
