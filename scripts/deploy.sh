#!/bin/sh
# Usage: sh scripts/deploy.sh myapp:<tag>
# Starts the new image, waits for its health check, restores the old image on failure.
set -eu

NEW_IMAGE="$1"
OLD_IMAGE=$(docker inspect --format '{{.Config.Image}}' myapp 2>/dev/null || true)

up() {
    APP_IMAGE="$1" docker compose -p myapp up -d --no-build --wait --wait-timeout 90
}

if up "$NEW_IMAGE"; then
    echo "Deployment successful: $NEW_IMAGE"
else
    echo "Deployment failed: $NEW_IMAGE"
    docker logs --tail 100 myapp || true
    if [ -n "$OLD_IMAGE" ]; then
        echo "Restoring $OLD_IMAGE"
        up "$OLD_IMAGE" || echo "ROLLBACK ALSO FAILED - check the server now"
    else
        APP_IMAGE="$NEW_IMAGE" docker compose -p myapp down
    fi
    exit 1
fi

# Keep the 5 newest images so the disk does not fill. An image in use is not removed.
docker images myapp --format '{{.Repository}}:{{.Tag}}' | tail -n +6 | xargs -r docker rmi || true
docker image prune -f || true
docker builder prune -f --filter until=168h || true
