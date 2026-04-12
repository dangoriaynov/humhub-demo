#!/bin/bash
# Check that all required tools are installed
set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

errors=0

check_command() {
    local cmd="$1"
    local label="${2:-$cmd}"
    local required="${3:-true}"

    if command -v "$cmd" &>/dev/null; then
        local version
        case "$cmd" in
            kubectl) version=$(kubectl version --client 2>/dev/null | head -1) ;;
            helm)    version="Helm $(helm version --short 2>/dev/null)" ;;
            minikube) version="minikube $(minikube version --short 2>/dev/null)" ;;
            trivy)   version=$(trivy --version 2>/dev/null | head -1) ;;
            *)       version=$("$cmd" --version 2>/dev/null | head -1 || echo "unknown") ;;
        esac
        echo -e "${GREEN}[OK]${NC}   $label  - ${version:-unknown}"
    else
        if [[ "$required" == "true" ]]; then
            echo -e "${RED}[MISSING]${NC} $label"
            errors=$((errors + 1))
        else
            echo -e "${YELLOW}[MISSING]${NC} $label (optional)"
        fi
    fi
}

echo "=== HumHub Deployment  - Prerequisite Check ==="
echo ""

echo "--- Required ---"
check_command docker "Docker"

# Docker Compose is a subcommand (docker compose), not a standalone binary
if docker compose version &>/dev/null; then
    echo -e "${GREEN}[OK]${NC}   Docker Compose  - $(docker compose version --short 2>/dev/null)"
else
    echo -e "${RED}[MISSING]${NC} Docker Compose (v2 plugin)"
    errors=$((errors + 1))
fi

echo ""
echo "--- Required for Kubernetes ---"
check_command kubectl "kubectl" false
check_command helm "Helm" false
check_command minikube "minikube (or other K8s cluster)" false

echo ""
echo "--- Optional ---"
check_command trivy "Trivy (vulnerability scanner)" false

echo ""
echo "--- Project Structure ---"
for dir in "$PROJECT_DIR/humhub-container" "$PROJECT_DIR/humhub-infra"; do
    if [[ -d "$dir" ]]; then
        echo -e "${GREEN}[OK]${NC}   $(basename "$dir")/"
    else
        echo -e "${RED}[MISSING]${NC} $(basename "$dir")/"
        errors=$((errors + 1))
    fi
done

if [[ -f "$PROJECT_DIR/humhub-container/Dockerfile" ]]; then
    echo -e "${GREEN}[OK]${NC}   humhub-container/Dockerfile"
else
    echo -e "${RED}[MISSING]${NC} humhub-container/Dockerfile"
    errors=$((errors + 1))
fi

echo ""
if [[ $errors -gt 0 ]]; then
    echo -e "${RED}Found $errors issue(s). Please install missing tools before proceeding.${NC}"
    exit 1
else
    echo -e "${GREEN}All prerequisites satisfied.${NC}"
fi
