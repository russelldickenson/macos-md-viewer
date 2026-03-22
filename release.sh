#!/bin/bash
set -euo pipefail

VERSION="${1:-}"
DMG_PATH="${2:-}"

if [ -z "$VERSION" ] || [ -z "$DMG_PATH" ]; then
    echo "Usage: ./release.sh <version> <path-to-dmg>"
    echo "Example: ./release.sh 0.1.0 ~/Desktop/MarkDownReader.dmg"
    exit 1
fi

if [ ! -f "$DMG_PATH" ]; then
    echo "Error: DMG not found at ${DMG_PATH}"
    exit 1
fi

TAG="v${VERSION}"

echo "==> Tagging ${TAG}..."
git tag -a "$TAG" -m "Release ${VERSION}"
git push origin "$TAG"

echo "==> Creating GitLab release..."
glab release create "$TAG" \
    "${DMG_PATH}#MarkDownReader (DMG)" \
    --name "v${VERSION}" \
    --notes "Release ${VERSION}"

echo ""
echo "Done! Release ${TAG} published."
