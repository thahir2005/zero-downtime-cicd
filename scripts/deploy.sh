#!/usr/bin/env bash

set -Eeuo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM_FILE="$PROJECT_DIR/nginx/upstream.conf"

NGINX_CONTAINER="zero-downtime-nginx"
PROXY_URL="http://localhost:8080"

VERIFY_URL="${VERIFY_URL:-$PROXY_URL}"
VERIFY_ATTEMPTS="${VERIFY_ATTEMPTS:-15}"
VERIFY_INTERVAL="${VERIFY_INTERVAL:-2}"

TARGET="${1:-}"
EXPECTED_VERSION="${2:-}"

if [[ -z "$TARGET" || -z "$EXPECTED_VERSION" ]]; then
    echo "Usage: $0 <blue|green> <expected-version>"
    exit 1
fi

if [[ "$TARGET" != "blue" && "$TARGET" != "green" ]]; then
    echo "ERROR: Target must be blue or green."
    exit 1
fi

TARGET_CONTAINER="zero-downtime-$TARGET"

echo "===== DEPLOYMENT TARGET: $TARGET ====="

echo "===== CHECK TARGET HEALTH ====="

HEALTH="$(docker inspect "$TARGET_CONTAINER" \
    --format '{{.State.Health.Status}}')"

if [[ "$HEALTH" != "healthy" ]]; then
    echo "ERROR: Target is not healthy: $HEALTH"
    exit 1
fi

echo "PASS: Target is healthy."

echo "===== VERIFY TARGET VERSION ====="

TARGET_RESPONSE="$(docker exec "$TARGET_CONTAINER" \
    python -c "import urllib.request; print(urllib.request.urlopen('http://127.0.0.1:8000/version').read().decode())")"

if [[ "$TARGET_RESPONSE" != *"\"version\":\"$EXPECTED_VERSION\""* ]]; then
    echo "ERROR: Target version mismatch."
    echo "$TARGET_RESPONSE"
    exit 1
fi

echo "PASS: Target version is $EXPECTED_VERSION."

echo "===== BACKUP CURRENT UPSTREAM ====="

BACKUP_FILE="$(mktemp)"
trap 'rm -f "$BACKUP_FILE"' EXIT

cp "$UPSTREAM_FILE" "$BACKUP_FILE"

PREVIOUS_TARGET="$(sed -nE 's/^[[:space:]]*server[[:space:]]+(blue|green):8000;.*/\1/p' "$BACKUP_FILE" | head -n 1)"

if [[ -z "$PREVIOUS_TARGET" ]]; then
    echo "ERROR: Cannot identify previous backend."
    exit 1
fi

PREVIOUS_CONTAINER="zero-downtime-$PREVIOUS_TARGET"

PREVIOUS_RESPONSE="$(docker exec "$PREVIOUS_CONTAINER" \
    python -c "import urllib.request; print(urllib.request.urlopen('http://127.0.0.1:8000/version').read().decode())")"

PREVIOUS_VERSION="$(python3 -c 'import json,sys; print(json.loads(sys.argv[1])["version"])' "$PREVIOUS_RESPONSE")"

echo "Previous backend: $PREVIOUS_TARGET"
echo "Previous version: $PREVIOUS_VERSION"

rollback() {
    echo "===== AUTOMATIC ROLLBACK ====="

    cp "$BACKUP_FILE" "$UPSTREAM_FILE"

    if ! docker exec "$NGINX_CONTAINER" nginx -t; then
        echo "CRITICAL: Restored configuration is invalid."
        return 1
    fi

    if ! docker exec "$NGINX_CONTAINER" nginx -s reload; then
        echo "CRITICAL: Nginx rollback reload failed."
        return 1
    fi

    echo "===== VERIFY PRODUCTION RECOVERY ====="

    for attempt in $(seq 1 "$VERIFY_ATTEMPTS"); do
        RESPONSE="$(curl -fsS --max-time 3 "$PROXY_URL/version" 2>/dev/null || true)"

        if [[ "$RESPONSE" == *"\"version\":\"$PREVIOUS_VERSION\""* ]]; then
            echo "PASS: Production recovered to $PREVIOUS_VERSION."
            return 0
        fi

        echo "Rollback attempt $attempt: Expected $PREVIOUS_VERSION; response: $RESPONSE"
        sleep "$VERIFY_INTERVAL"
    done

    echo "CRITICAL: Rollback could not be verified."
    return 1
}

echo "===== UPDATE ACTIVE UPSTREAM ====="

cat > "$UPSTREAM_FILE" <<CONFIG
upstream active_backend {
    server $TARGET:8000;
    keepalive 32;
}
CONFIG

echo "===== VALIDATE NGINX ====="

if ! docker exec "$NGINX_CONTAINER" nginx -t; then
    echo "ERROR: Invalid target configuration."
    if ! rollback; then
        exit 2
    fi
    exit 1
fi

echo "===== GRACEFUL RELOAD ====="

if ! docker exec "$NGINX_CONTAINER" nginx -s reload; then
    echo "ERROR: Nginx reload failed."
    if ! rollback; then
        exit 2
    fi
    exit 1
fi

echo "===== VERIFY DEPLOYMENT TRAFFIC ====="

DEPLOYMENT_OK=false

for attempt in $(seq 1 "$VERIFY_ATTEMPTS"); do
    RESPONSE="$(curl -fsS --max-time 3 "$VERIFY_URL/version" 2>/dev/null || true)"

    if [[ "$RESPONSE" == *"\"version\":\"$EXPECTED_VERSION\""* ]]; then
        echo "PASS: Production serves $EXPECTED_VERSION."
        DEPLOYMENT_OK=true
        break
    fi

    echo "Attempt $attempt: Expected $EXPECTED_VERSION; response: $RESPONSE"
    sleep "$VERIFY_INTERVAL"
done

if [[ "$DEPLOYMENT_OK" != true ]]; then
    echo "ERROR: Post-deployment verification failed."

    if ! rollback; then
        echo "CRITICAL: Deployment and rollback both failed."
        exit 2
    fi

    echo "PASS: Previous production version restored."
    exit 1
fi

echo "===== DEPLOYMENT SUCCESSFUL ====="
echo "Active backend: $TARGET"
echo "Application version: $EXPECTED_VERSION"
