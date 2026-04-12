#!/bin/bash
# Start HumHub and MariaDB via Docker Compose
set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
INFRA_DIR="$PROJECT_DIR/humhub-infra"

echo "=== Starting HumHub with Docker Compose ==="
echo ""

docker compose -f "$INFRA_DIR/docker-compose.yml" up -d

echo ""
echo "=== Waiting for services to be healthy ==="

# Wait for MariaDB to become healthy
echo -n "MariaDB: "
retries=30
for ((i = 1; i <= retries; i++)); do
    status=$(docker compose -f "$INFRA_DIR/docker-compose.yml" ps mariadb --format '{{.Health}}' 2>/dev/null || echo "starting")
    if [[ "$status" == "healthy" ]]; then
        echo "healthy"
        break
    fi
    if [[ $i -eq $retries ]]; then
        echo "timeout (may still be starting)"
    fi
    sleep 2
done

# Wait for HumHub to respond
echo -n "HumHub: "
retries=60
for ((i = 1; i <= retries; i++)); do
    if curl -s -o /dev/null -w '%{http_code}' http://localhost:8080 2>/dev/null | grep -q '[23]'; then
        echo "ready"
        break
    fi
    if [[ $i -eq $retries ]]; then
        echo "timeout (check logs with: docker compose -f $INFRA_DIR/docker-compose.yml logs humhub)"
    fi
    sleep 5
done

echo ""
echo "=== Services ==="
docker compose -f "$INFRA_DIR/docker-compose.yml" ps
echo ""
echo "HumHub is available at: http://localhost:8080"
echo "Admin login: admin / admin123"
