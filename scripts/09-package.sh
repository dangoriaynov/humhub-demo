#!/bin/bash
# Package deliverables into tar.gz archives
set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

OUTPUT_DIR="${1:-$PROJECT_DIR}"

echo "=== Packaging HumHub deliverables ==="
echo "Output directory: ${OUTPUT_DIR}"
echo ""

cd "$PROJECT_DIR"

echo "--- Creating humhub-container.tar.gz ---"
tar -czf "${OUTPUT_DIR}/humhub-container.tar.gz" humhub-container/
ls -lh "${OUTPUT_DIR}/humhub-container.tar.gz"

echo ""
echo "--- Creating humhub-infra.tar.gz ---"
tar -czf "${OUTPUT_DIR}/humhub-infra.tar.gz" humhub-infra/
ls -lh "${OUTPUT_DIR}/humhub-infra.tar.gz"

echo ""
echo "=== Packaging complete ==="
echo "Deliverables:"
echo "  ${OUTPUT_DIR}/humhub-container.tar.gz"
echo "  ${OUTPUT_DIR}/humhub-infra.tar.gz"
