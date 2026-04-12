#!/bin/bash
# Run Trivy vulnerability scan on the HumHub container image
set -o errexit
set -o nounset
set -o pipefail

IMAGE_NAME="${HUMHUB_IMAGE_NAME:-humhub}"
IMAGE_TAG="${HUMHUB_IMAGE_TAG:-1.18.2}"
OUTPUT_FORMAT="${1:-table}"

echo "=== Scanning ${IMAGE_NAME}:${IMAGE_TAG} for vulnerabilities ==="
echo ""

if ! command -v trivy &>/dev/null; then
    echo "ERROR: trivy is not installed."
    echo "Install: https://aquasecurity.github.io/trivy/latest/getting-started/installation/"
    exit 1
fi

case "$OUTPUT_FORMAT" in
    json)
        REPORT_FILE="trivy-report.json"
        echo "Output: JSON → ${REPORT_FILE}"
        trivy image "${IMAGE_NAME}:${IMAGE_TAG}" \
            --severity HIGH,CRITICAL \
            --format json \
            --output "$REPORT_FILE"
        echo ""
        echo "Report saved to: ${REPORT_FILE}"
        ;;
    full)
        echo "Scanning all severity levels..."
        trivy image "${IMAGE_NAME}:${IMAGE_TAG}"
        ;;
    *)
        echo "Scanning HIGH and CRITICAL..."
        trivy image "${IMAGE_NAME}:${IMAGE_TAG}" --severity HIGH,CRITICAL
        ;;
esac
