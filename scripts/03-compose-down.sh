#!/bin/bash
# Stop HumHub Docker Compose stack
set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
INFRA_DIR="$PROJECT_DIR/humhub-infra"

REMOVE_VOLUMES="${1:-}"

echo "=== Stopping HumHub Docker Compose stack ==="

if [[ "$REMOVE_VOLUMES" == "--volumes" || "$REMOVE_VOLUMES" == "-v" ]]; then
    echo "Removing containers AND volumes (all data will be lost)..."
    docker compose -f "$INFRA_DIR/docker-compose.yml" down -v
else
    echo "Removing containers (volumes preserved)..."
    docker compose -f "$INFRA_DIR/docker-compose.yml" down
    echo ""
    echo "Tip: pass --volumes to also remove persistent data"
fi

echo ""
echo "=== Stack stopped ==="
