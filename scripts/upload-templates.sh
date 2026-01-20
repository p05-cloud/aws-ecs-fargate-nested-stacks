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
    echo "Usage: $0 <s3-bucket> [prefix]"
    echo "  s3-bucket: S3 bucket name"
    echo "  prefix:    Optional prefix (default: templates/nested)"
    exit 1
}

[[ $# -lt 1 ]] && usage

S3_BUCKET=$1
S3_PREFIX=${2:-"templates/nested"}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NESTED_DIR="$(dirname "$SCRIPT_DIR")/templates/nested"
REGION=$(aws configure get region || echo "us-east-1")

log_info "Uploading templates to s3://${S3_BUCKET}/${S3_PREFIX}/"

# Check bucket exists, create if not
if ! aws s3api head-bucket --bucket "$S3_BUCKET" 2>/dev/null; then
    log_info "Creating bucket: ${S3_BUCKET}"
    if [[ "$REGION" == "us-east-1" ]]; then
        aws s3api create-bucket --bucket "$S3_BUCKET"
    else
        aws s3api create-bucket --bucket "$S3_BUCKET" \
            --create-bucket-configuration LocationConstraint="$REGION"
    fi
    aws s3api put-bucket-versioning --bucket "$S3_BUCKET" \
        --versioning-configuration Status=Enabled
fi

# Upload templates
for template in "${NESTED_DIR}"/*.yaml; do
    filename=$(basename "$template")
    log_info "Uploading: ${filename}"
    aws s3 cp "$template" "s3://${S3_BUCKET}/${S3_PREFIX}/${filename}" \
        --content-type "application/x-yaml"
done

log_success "Upload complete!"
log_info "Update parameters with:"
log_info "  TemplateS3Bucket: ${S3_BUCKET}"
log_info "  TemplateS3Prefix: ${S3_PREFIX}"
