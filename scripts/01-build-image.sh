#!/bin/bash
# Build the HumHub container image
set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
CONTAINER_DIR="$PROJECT_DIR/humhub-container"

IMAGE_NAME="${HUMHUB_IMAGE_NAME:-humhub}"
IMAGE_TAG="${HUMHUB_IMAGE_TAG:-1.18.2}"
PLATFORM="${HUMHUB_BUILD_PLATFORM:-}"

echo "=== Building HumHub container image ==="
echo "Image: ${IMAGE_NAME}:${IMAGE_TAG}"
echo "Context: ${CONTAINER_DIR}"
echo ""

build_args=(
    -t "${IMAGE_NAME}:${IMAGE_TAG}"
    -f "${CONTAINER_DIR}/Dockerfile"
)

if [[ -n "$PLATFORM" ]]; then
    echo "Platform: ${PLATFORM}"
    build_args+=(--platform "$PLATFORM")
fi

docker build "${build_args[@]}" "$CONTAINER_DIR"

echo ""
echo "=== Build complete ==="
echo "Image: ${IMAGE_NAME}:${IMAGE_TAG}"
docker images "${IMAGE_NAME}:${IMAGE_TAG}"
