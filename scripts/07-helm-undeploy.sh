#!/bin/bash
# Remove HumHub Helm release from Kubernetes
set -o errexit
set -o nounset
set -o pipefail

RELEASE_NAME="${HUMHUB_RELEASE_NAME:-humhub}"
NAMESPACE="${HUMHUB_NAMESPACE:-default}"

echo "=== Removing HumHub Helm release ==="
echo "Release:   ${RELEASE_NAME}"
echo "Namespace: ${NAMESPACE}"
echo ""

helm uninstall "$RELEASE_NAME" --namespace "$NAMESPACE"

echo ""
echo "=== Release removed ==="
echo ""
echo "Note: PersistentVolumeClaims are retained. To remove them:"
echo "  kubectl delete pvc -l app.kubernetes.io/instance=${RELEASE_NAME} -n ${NAMESPACE}"
