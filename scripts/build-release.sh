#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

echo "===== RELEASE PREFLIGHT ====="

if [[ -n "$(git status --porcelain)" ]]; then
    echo "ERROR: Git working tree is not clean."
    echo "Commit or discard changes before creating a release."
    exit 1
fi

GIT_SHA="$(git rev-parse --verify HEAD)"
SHORT_SHA="${GIT_SHA:0:12}"

IMAGE_NAME="zero-downtime-api"
IMAGE_TAG="release-${SHORT_SHA}"
IMAGE_REF="${IMAGE_NAME}:${IMAGE_TAG}"

if docker image inspect "$IMAGE_REF" >/dev/null 2>&1; then
    echo "ERROR: Release image already exists: $IMAGE_REF"
    echo "Refusing to overwrite an existing release tag."
    exit 1
fi

SOURCE_URL="$(git config --get remote.origin.url)"

echo "Git commit: $GIT_SHA"
echo "Release image: $IMAGE_REF"

echo "===== BUILD IMMUTABLE RELEASE IMAGE ====="

docker build \
    --build-arg "APP_VERSION=${IMAGE_TAG}" \
    --label "org.opencontainers.image.revision=${GIT_SHA}" \
    --label "org.opencontainers.image.source=${SOURCE_URL}" \
    --label "org.opencontainers.image.title=${IMAGE_NAME}" \
    --tag "$IMAGE_REF" \
    .

echo "===== VERIFY RELEASE IMAGE ====="

ACTUAL_ID="$(docker image inspect "$IMAGE_REF" --format '{{.Id}}')"

ACTUAL_REVISION="$(
    docker image inspect "$IMAGE_REF" \
        --format '{{index .Config.Labels "org.opencontainers.image.revision"}}'
)"

if [[ "$ACTUAL_REVISION" != "$GIT_SHA" ]]; then
    echo "ERROR: Release image revision mismatch."
    exit 1
fi

echo "PASS: Release image created."
echo "Image: $IMAGE_REF"
echo "Image ID: $ACTUAL_ID"
echo "Source commit: $ACTUAL_REVISION"

echo "===== RELEASE BUILD COMPLETE ====="
