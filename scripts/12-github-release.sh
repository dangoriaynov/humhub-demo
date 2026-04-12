#!/bin/bash
# (Re-)create a GitHub Release with the three deliverables.
#
# Packages humhub-container.tar.gz and humhub-infra.tar.gz, copies
# README-release.md as README.md, and uploads all three to a GitHub
# Release. If the release with the same tag already exists, it is
# deleted and recreated.
#
# Required tools: gh (GitHub CLI), tar
# Required env: gh must be authenticated (gh auth status)
set -o errexit
set -o nounset
set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

TAG="${HUMHUB_RELEASE_TAG:-1.18.2-debian-12-r0}"
REPO="${HUMHUB_RELEASE_REPO:-dangoriaynov/humhub-demo}"
TITLE="${HUMHUB_RELEASE_TITLE:-HumHub ${TAG}}"
WORK_DIR="${HUMHUB_RELEASE_WORK_DIR:-$(mktemp -d)}"

echo "=== GitHub Release ==="
echo "Tag:   ${TAG}"
echo "Repo:  ${REPO}"
echo "Title: ${TITLE}"
echo ""

# Sanity checks
if ! command -v gh &>/dev/null; then
    echo "ERROR: GitHub CLI (gh) is not installed."
    echo "Install: https://cli.github.com/"
    exit 1
fi

if ! gh auth status &>/dev/null; then
    echo "ERROR: gh is not authenticated. Run: gh auth login"
    exit 1
fi

# Source files
README_SRC="$PROJECT_DIR/README-release.md"
if [[ ! -f "$README_SRC" ]]; then
    echo "ERROR: ${README_SRC} not found."
    exit 1
fi

# 1. Package deliverables
echo "--- Packaging deliverables ---"
"$SCRIPT_DIR/09-package.sh" "$WORK_DIR"
cp "$README_SRC" "$WORK_DIR/README.md"
echo ""

# 2. Delete existing release if present (so we can recreate)
if gh release view "$TAG" --repo "$REPO" &>/dev/null; then
    echo "--- Removing existing release ${TAG} ---"
    gh release delete "$TAG" --repo "$REPO" --yes
    echo ""
fi

# 3. Create the release with all three assets
echo "--- Creating release ${TAG} ---"
gh release create "$TAG" \
    "$WORK_DIR/humhub-container.tar.gz" \
    "$WORK_DIR/humhub-infra.tar.gz" \
    "$WORK_DIR/README.md" \
    --repo "$REPO" \
    --title "$TITLE" \
    --notes "Deliverables for HumHub Bitnami container deployment.

## Assets
- **humhub-container.tar.gz** - Dockerfile and all container files for docker build
- **humhub-infra.tar.gz** - Docker Compose file and Helm chart
- **README.md** - Build, deploy, and configuration documentation"

# 4. Clean up temp files
rm -f "$WORK_DIR/humhub-container.tar.gz" "$WORK_DIR/humhub-infra.tar.gz" "$WORK_DIR/README.md"

echo ""
echo "=== Release published ==="
gh release view "$TAG" --repo "$REPO" 2>&1 | grep -E "^(url|asset):"
