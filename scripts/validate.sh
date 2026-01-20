#!/bin/bash
set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATES_DIR="$(dirname "$SCRIPT_DIR")/templates"
ERRORS=0

echo -e "${BLUE}Validating CloudFormation templates...${NC}"

# Validate master
echo -n "  master.yaml: "
if aws cloudformation validate-template --template-body "file://${TEMPLATES_DIR}/master.yaml" &>/dev/null; then
    echo -e "${GREEN}✓${NC}"
else
    echo -e "${RED}✗${NC}"
    ((ERRORS++))
fi

# Validate nested
for template in "${TEMPLATES_DIR}/nested"/*.yaml; do
    filename=$(basename "$template")
    echo -n "  nested/${filename}: "
    if aws cloudformation validate-template --template-body "file://${template}" &>/dev/null; then
        echo -e "${GREEN}✓${NC}"
    else
        echo -e "${RED}✗${NC}"
        ((ERRORS++))
    fi
done

# Run cfn-lint if available
if command -v cfn-lint &>/dev/null; then
    echo -e "\n${BLUE}Running cfn-lint...${NC}"
    cfn-lint "${TEMPLATES_DIR}/master.yaml" "${TEMPLATES_DIR}/nested/"*.yaml || true
fi

if [[ $ERRORS -eq 0 ]]; then
    echo -e "\n${GREEN}All templates validated successfully!${NC}"
    exit 0
else
    echo -e "\n${RED}Validation failed: ${ERRORS} error(s)${NC}"
    exit 1
fi
