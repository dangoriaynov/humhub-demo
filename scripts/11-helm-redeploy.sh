#!/bin/bash
# Re-deploy HumHub via Helm, reusing an existing PersistentVolumeClaim.
#
# Use this after 07-helm-undeploy.sh when you want to verify persistence:
# the HumHub PVC has a helm.sh/resource-policy: keep annotation, so
# `helm uninstall` leaves the volume intact. This script reinstalls while
# pointing at the existing claim so HumHub restores the persisted data
# instead of running a fresh install wizard.
#
# Expected log line on first request after restart:
#   Persisted data detected. Restoring...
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
EXISTING_PVC="${HUMHUB_EXISTING_PVC:-humhub}"

echo "=== Re-deploying HumHub to Kubernetes (reusing existing PVC) ==="
echo "Release:       ${RELEASE_NAME}"
echo "Namespace:     ${NAMESPACE}"
echo "Existing PVC:  ${EXISTING_PVC}"
echo ""

# Check cluster connectivity
if ! kubectl cluster-info &>/dev/null; then
    echo "ERROR: Cannot connect to Kubernetes cluster."
    exit 1
fi

# Verify the existing PVC is actually present
if ! kubectl get pvc "$EXISTING_PVC" --namespace "$NAMESPACE" &>/dev/null; then
    echo "ERROR: PersistentVolumeClaim '${EXISTING_PVC}' not found in namespace '${NAMESPACE}'."
    echo "Did you run 06-helm-deploy.sh first, then 07-helm-undeploy.sh (without deleting PVCs)?"
    exit 1
fi

echo "--- Reinstalling Helm release with existingClaim=${EXISTING_PVC} ---"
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
    --set "persistence.existingClaim=${EXISTING_PVC}" \
    --wait \
    --timeout 15m

echo ""
echo "=== Re-deploy complete ==="
echo ""
echo "--- Verify that persisted data was restored ---"
kubectl logs deploy/"$RELEASE_NAME" --namespace "$NAMESPACE" 2>/dev/null | grep -E "Persisted data|Fresh installation" | head -3 || true
echo ""
echo "--- Access HumHub ---"
echo "./scripts/10-port-forward.sh"
echo "Then open: http://localhost:8080/"
echo "Login: admin / ${ADMIN_PASSWORD}"
