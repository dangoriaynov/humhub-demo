#!/bin/bash
# Follow logs from the Docker Compose stack
set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
INFRA_DIR="$PROJECT_DIR/humhub-infra"

SERVICE="${1:-}"

echo "=== HumHub Docker Compose logs ==="
echo "Press Ctrl+C to stop"
echo ""

if [[ -n "$SERVICE" ]]; then
    docker compose -f "$INFRA_DIR/docker-compose.yml" logs -f "$SERVICE"
else
    docker compose -f "$INFRA_DIR/docker-compose.yml" logs -f
fi
