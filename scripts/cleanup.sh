#!/bin/bash
set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

usage() {
    echo "Usage: $0 <stack-name> [--force]"
    exit 1
}

[[ $# -lt 1 ]] && usage

STACK_NAME=$1
FORCE=${2:-""}

# Check if stack exists
if ! aws cloudformation describe-stacks --stack-name "$STACK_NAME" &>/dev/null; then
    echo -e "${YELLOW}Stack does not exist: ${STACK_NAME}${NC}"
    exit 0
fi

# Confirmation
if [[ "$FORCE" != "--force" ]]; then
    echo -e "${YELLOW}WARNING: This will DELETE stack '${STACK_NAME}' and all resources!${NC}"
    read -p "Are you sure? (yes/no): " CONFIRM
    [[ "$CONFIRM" != "yes" ]] && { echo "Cancelled"; exit 0; }
fi

echo -e "${BLUE}Deleting stack: ${STACK_NAME}${NC}"

# Scale down ECS service first
SERVICE_ARN=$(aws cloudformation describe-stack-resources \
    --stack-name "$STACK_NAME" \
    --query 'StackResources[?ResourceType==`AWS::ECS::Service`].PhysicalResourceId' \
    --output text 2>/dev/null || echo "")

if [[ -n "$SERVICE_ARN" ]]; then
    CLUSTER=$(echo "$SERVICE_ARN" | cut -d'/' -f2)
    SERVICE=$(echo "$SERVICE_ARN" | cut -d'/' -f3)
    echo -e "${BLUE}Scaling down service to 0...${NC}"
    aws ecs update-service --cluster "$CLUSTER" --service "$SERVICE" \
        --desired-count 0 --no-cli-pager 2>/dev/null || true
    sleep 10
fi

# Delete stack
aws cloudformation delete-stack --stack-name "$STACK_NAME"
echo -e "${BLUE}Waiting for deletion...${NC}"
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME"

echo -e "${GREEN}Stack deleted successfully!${NC}"
