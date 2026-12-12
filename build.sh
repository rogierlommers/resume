#!/usr/bin/env bash
set -euo pipefail

echo "building container"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

# Local build only: CI publishes images, What's Up Docker deploys them.
IMAGE="${IMAGE:-rogierlommers/resume}"
TAG="${TAG:-local}"

# build binary
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags="-s -w" -o ./bin/resume ./src/*.go

# build container
docker build -t "$IMAGE:$TAG" .
