#!/bin/bash
# Deploy HumHub to Kubernetes via Helm
set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
INFRA_DIR="$PROJECT_DIR/humhub-infra"
CHART_DIR="$INFRA_DIR/humhub"

RELEASE_NAME="${HUMHUB_RELEASE_NAME:-humhub}"
NAMESPACE="${HUMHUB_NAMESPACE:-default}"
ADMIN_PASSWORD="${HUMHUB_ADMIN_PASSWORD:-admin123}"
DB_PASSWORD="${HUMHUB_DB_PASSWORD:-humhubdb123}"
DB_ROOT_PASSWORD="${HUMHUB_DB_ROOT_PASSWORD:-rootpass123}"
IMAGE_NAME="${HUMHUB_IMAGE_NAME:-humhub}"
IMAGE_TAG="${HUMHUB_IMAGE_TAG:-1.18.2}"

echo "=== Deploying HumHub to Kubernetes ==="
echo "Release:   ${RELEASE_NAME}"
echo "Namespace: ${NAMESPACE}"
echo "Chart:     ${CHART_DIR}"
echo ""

# Check if Docker Compose stack is running
if docker compose -f "$INFRA_DIR/docker-compose.yml" ps --quiet 2>/dev/null | grep -q .; then
    echo "WARNING: Docker Compose stack is still running."
    echo "Stopping it before Helm deployment..."
    docker compose -f "$INFRA_DIR/docker-compose.yml" down -v
    echo ""
fi

# Check cluster connectivity
if ! kubectl cluster-info &>/dev/null; then
    echo "ERROR: Cannot connect to Kubernetes cluster."
    echo "Start minikube with: minikube start"
    exit 1
fi

echo "--- Updating Helm dependencies ---"
helm dependency update "$CHART_DIR"
echo ""

echo "--- Installing/upgrading Helm release ---"
helm upgrade --install "$RELEASE_NAME" "$CHART_DIR" \
    --namespace "$NAMESPACE" \
    --create-namespace \
    --set image.registry="" \
    --set image.repository="$IMAGE_NAME" \
    --set image.tag="$IMAGE_TAG" \
    --set image.pullPolicy=Never \
    --set humhubAdminPassword="$ADMIN_PASSWORD" \
    --set mariadb.auth.password="$DB_PASSWORD" \
    --set mariadb.auth.rootPassword="$DB_ROOT_PASSWORD" \
    --set mariadb.image.tag=latest \
    --wait \
    --timeout 10m

echo ""
echo "=== Deployment complete ==="
echo ""
helm status "$RELEASE_NAME" --namespace "$NAMESPACE"
echo ""
echo "--- Access HumHub ---"
echo "kubectl port-forward --namespace $NAMESPACE svc/$RELEASE_NAME 8080:80"
echo "Then open: http://localhost:8080/"
echo "Login: admin / ${ADMIN_PASSWORD}"
