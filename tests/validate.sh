#!/usr/bin/env bash
# ============================================================================
# Infrastructure Validation Script
# ============================================================================
# Runs terraform validate and optional tflint across all modules and
# environments. Intended for CI/CD pipelines and local pre-commit checks.
# ============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

ERRORS=0
WARNINGS=0

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
    ((WARNINGS++))
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
    ((ERRORS++))
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."

    if ! command -v terraform &> /dev/null; then
        log_error "terraform is not installed"
        exit 1
    fi

    TERRAFORM_VERSION=$(terraform version -json | jq -r '.terraform_version')
    log_info "Terraform version: ${TERRAFORM_VERSION}"

    if command -v tflint &> /dev/null; then
        TFLINT_VERSION=$(tflint --version | head -1)
        log_info "tflint version: ${TFLINT_VERSION}"
        HAS_TFLINT=true
    else
        log_warn "tflint is not installed, skipping lint checks"
        HAS_TFLINT=false
    fi
}

# Validate terraform formatting
check_formatting() {
    log_info "Checking Terraform formatting..."

    if ! terraform -chdir="${PROJECT_DIR}" fmt -recursive -check -diff; then
        log_error "Terraform files are not properly formatted. Run: make fmt"
    else
        log_info "All files properly formatted"
    fi
}

# Validate modules
validate_modules() {
    log_info "Validating Terraform modules..."

    for module_dir in "${PROJECT_DIR}"/modules/*/; do
        module_name=$(basename "${module_dir}")
        log_info "  Validating module: ${module_name}"

        # Initialize without backend
        if ! terraform -chdir="${module_dir}" init -backend=false -input=false > /dev/null 2>&1; then
            log_error "Failed to initialize module: ${module_name}"
            continue
        fi

        # Validate
        if ! terraform -chdir="${module_dir}" validate; then
            log_error "Validation failed for module: ${module_name}"
        fi

        # Lint (if available)
        if [[ "${HAS_TFLINT}" == "true" ]]; then
            if ! tflint --chdir="${module_dir}" 2>/dev/null; then
                log_warn "tflint warnings in module: ${module_name}"
            fi
        fi
    done
}

# Validate environments
validate_environments() {
    log_info "Validating environment configurations..."

    for env_dir in "${PROJECT_DIR}"/environments/*/; do
        env_name=$(basename "${env_dir}")
        log_info "  Validating environment: ${env_name}"

        # Initialize without backend (skip backend config for validation)
        if ! terraform -chdir="${env_dir}" init -backend=false -input=false > /dev/null 2>&1; then
            log_error "Failed to initialize environment: ${env_name}"
            continue
        fi

        # Validate
        if ! terraform -chdir="${env_dir}" validate; then
            log_error "Validation failed for environment: ${env_name}"
        fi
    done
}

# Check for security issues
check_security() {
    log_info "Running basic security checks..."

    # Check for hardcoded credentials
    if grep -r "AKIA[0-9A-Z]\{16\}" "${PROJECT_DIR}" --include="*.tf" --include="*.tfvars" 2>/dev/null; then
        log_error "Potential AWS access key found in Terraform files!"
    fi

    # Check for hardcoded secrets
    if grep -ri "password\s*=" "${PROJECT_DIR}" --include="*.tf" --include="*.tfvars" 2>/dev/null | grep -v "variable\|description\|#"; then
        log_warn "Potential hardcoded password found"
    fi

    # Check that all S3 buckets block public access
    if grep -r "aws_s3_bucket " "${PROJECT_DIR}"/modules/ --include="*.tf" -l | while read -r file; do
        dir=$(dirname "${file}")
        if ! grep -q "aws_s3_bucket_public_access_block" "${dir}"/*.tf 2>/dev/null; then
            log_warn "S3 bucket in ${file} may not have public access block"
        fi
    done; then
        true
    fi

    log_info "Security checks complete"
}

# Main
main() {
    echo "============================================================"
    echo "  Lakehouse Infrastructure Validation"
    echo "============================================================"
    echo ""

    check_prerequisites
    echo ""
    check_formatting
    echo ""
    validate_modules
    echo ""
    validate_environments
    echo ""
    check_security
    echo ""

    echo "============================================================"
    echo "  Results: ${ERRORS} errors, ${WARNINGS} warnings"
    echo "============================================================"

    if [[ ${ERRORS} -gt 0 ]]; then
        log_error "Validation FAILED with ${ERRORS} error(s)"
        exit 1
    elif [[ ${WARNINGS} -gt 0 ]]; then
        log_warn "Validation PASSED with ${WARNINGS} warning(s)"
        exit 0
    else
        log_info "Validation PASSED - all checks clean"
        exit 0
    fi
}

main "$@"
