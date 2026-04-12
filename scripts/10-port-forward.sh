#!/bin/bash
# Forward a local port to a Kubernetes service (foreground, blocks until Ctrl+C)
set -o errexit
set -o nounset
set -o pipefail

SERVICE="${1:-humhub}"
LOCAL_PORT="${2:-8080}"
REMOTE_PORT="${3:-80}"
NAMESPACE="${HUMHUB_NAMESPACE:-default}"

echo "=== Port-forward to Kubernetes service ==="
echo "Service:     svc/${SERVICE}"
echo "Namespace:   ${NAMESPACE}"
echo "Local port:  ${LOCAL_PORT}"
echo "Remote port: ${REMOTE_PORT}"
echo ""

# Check cluster connectivity
if ! kubectl cluster-info &>/dev/null; then
    echo "ERROR: Cannot connect to Kubernetes cluster."
    exit 1
fi

# Check service exists
if ! kubectl get svc "$SERVICE" -n "$NAMESPACE" &>/dev/null; then
    echo "ERROR: Service '${SERVICE}' not found in namespace '${NAMESPACE}'."
    exit 1
fi

echo "Forwarding http://localhost:${LOCAL_PORT} -> svc/${SERVICE}:${REMOTE_PORT}"
echo "Press Ctrl+C to stop."
echo ""

exec kubectl port-forward --namespace "$NAMESPACE" "svc/${SERVICE}" "${LOCAL_PORT}:${REMOTE_PORT}"
