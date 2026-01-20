#!/bin/bash
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }

usage() {
    echo "Usage: $0 <environment> [stack-name]"
    echo "  environment: dev, staging, prod"
    echo "  stack-name:  Optional stack name (default: ecs-service-<env>)"
    exit 1
}

[[ $# -lt 1 ]] && usage

ENV=$1
STACK_NAME=${2:-"ecs-service-${ENV}"}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
TEMPLATE="${PROJECT_ROOT}/templates/master.yaml"
PARAMS="${PROJECT_ROOT}/parameters/${ENV}.json"

[[ ! -f "$TEMPLATE" ]] && { log_error "Template not found: $TEMPLATE"; exit 1; }
[[ ! -f "$PARAMS" ]] && { log_error "Parameters not found: $PARAMS"; exit 1; }

log_info "Deploying ${STACK_NAME} to ${ENV}..."

# Validate
aws cloudformation validate-template --template-body "file://${TEMPLATE}" > /dev/null
log_success "Template validation passed"

# Check if stack exists
if aws cloudformation describe-stacks --stack-name "$STACK_NAME" &>/dev/null; then
    ACTION="update-stack"
    WAIT="stack-update-complete"
    log_info "Updating existing stack..."
else
    ACTION="create-stack"
    WAIT="stack-create-complete"
    log_info "Creating new stack..."
fi

# Deploy
aws cloudformation ${ACTION} \
    --stack-name "${STACK_NAME}" \
    --template-body "file://${TEMPLATE}" \
    --parameters "file://${PARAMS}" \
    --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM CAPABILITY_AUTO_EXPAND \
    --tags "$(jq -r '.Tags | map("Key=\(.Key),Value=\(.Value)") | join(" ")' "$PARAMS")" \
    2>&1 || {
        if [[ "$ACTION" == "update-stack" ]]; then
            log_info "No updates to perform"
            exit 0
        fi
        exit 1
    }

log_info "Waiting for stack operation..."
aws cloudformation wait "$WAIT" --stack-name "$STACK_NAME"

log_success "Deployment complete!"
aws cloudformation describe-stacks --stack-name "$STACK_NAME" \
    --query 'Stacks[0].Outputs[*].[OutputKey,OutputValue]' --output table
