#!/bin/bash
# Remove all HumHub resources and return the system to its initial state
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
INFRA_DIR="$PROJECT_DIR/humhub-infra"

IMAGE_NAME="${HUMHUB_IMAGE_NAME:-humhub}"
IMAGE_TAG="${HUMHUB_IMAGE_TAG:-1.18.2}"
RELEASE_NAME="${HUMHUB_RELEASE_NAME:-humhub}"
NAMESPACE="${HUMHUB_NAMESPACE:-default}"

echo "=== HumHub Full Cleanup ==="
echo ""
echo "This will remove:"
echo "  - Docker Compose stack (containers + volumes)"
echo "  - Helm release and PVCs"
echo "  - Locally built container image"
echo "  - Downloaded Helm chart dependencies"
echo ""

# 1. Docker Compose
echo "--- Docker Compose ---"
if docker compose -f "$INFRA_DIR/docker-compose.yml" ps --quiet 2>/dev/null | grep -q .; then
    echo "Stopping and removing Compose stack..."
    docker compose -f "$INFRA_DIR/docker-compose.yml" down -v 2>/dev/null || true
else
    echo "No running Compose stack found."
    # Still try to remove orphaned volumes
    docker compose -f "$INFRA_DIR/docker-compose.yml" down -v 2>/dev/null || true
fi

# 2. Helm release
echo ""
echo "--- Kubernetes / Helm ---"
if helm status "$RELEASE_NAME" --namespace "$NAMESPACE" &>/dev/null; then
    echo "Uninstalling Helm release '${RELEASE_NAME}'..."
    helm uninstall "$RELEASE_NAME" --namespace "$NAMESPACE"
    echo "Removing PersistentVolumeClaims..."
    kubectl delete pvc -l "app.kubernetes.io/instance=${RELEASE_NAME}" -n "$NAMESPACE" 2>/dev/null || true
else
    echo "No Helm release '${RELEASE_NAME}' found."
    # Still try to clean up leftover PVCs
    kubectl delete pvc -l "app.kubernetes.io/instance=${RELEASE_NAME}" -n "$NAMESPACE" 2>/dev/null || true
fi

# 3. Container image
echo ""
echo "--- Container Image ---"
if docker image inspect "${IMAGE_NAME}:${IMAGE_TAG}" &>/dev/null; then
    echo "Removing image ${IMAGE_NAME}:${IMAGE_TAG}..."
    docker rmi "${IMAGE_NAME}:${IMAGE_TAG}"
else
    echo "Image ${IMAGE_NAME}:${IMAGE_TAG} not found."
fi

# 4. Helm chart dependencies
echo ""
echo "--- Helm Chart Dependencies ---"
CHARTS_DIR="$INFRA_DIR/humhub/charts"
LOCK_FILE="$INFRA_DIR/humhub/Chart.lock"
if [[ -d "$CHARTS_DIR" ]] || [[ -f "$LOCK_FILE" ]]; then
    echo "Removing downloaded chart dependencies..."
    rm -rf "$CHARTS_DIR" "$LOCK_FILE"
else
    echo "No chart dependencies to remove."
fi

echo ""
echo "=== Cleanup complete ==="
echo "Your system is back to its initial state."
