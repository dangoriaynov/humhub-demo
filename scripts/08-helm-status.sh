#!/bin/bash
# Show status of the HumHub Helm deployment
set -o errexit
set -o nounset
set -o pipefail

RELEASE_NAME="${HUMHUB_RELEASE_NAME:-humhub}"
NAMESPACE="${HUMHUB_NAMESPACE:-default}"

echo "=== HumHub Helm Release Status ==="
echo ""

echo "--- Helm Release ---"
helm status "$RELEASE_NAME" --namespace "$NAMESPACE" 2>/dev/null || {
    echo "Release '${RELEASE_NAME}' not found in namespace '${NAMESPACE}'."
    exit 0
}

echo ""
echo "--- Pods ---"
kubectl get pods -l "app.kubernetes.io/instance=${RELEASE_NAME}" -n "$NAMESPACE" -o wide

echo ""
echo "--- Services ---"
kubectl get svc -l "app.kubernetes.io/instance=${RELEASE_NAME}" -n "$NAMESPACE"

echo ""
echo "--- PVCs ---"
kubectl get pvc -l "app.kubernetes.io/instance=${RELEASE_NAME}" -n "$NAMESPACE"
