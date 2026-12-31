# Deployment Guide

## 1. Prerequisites

- Docker running.
- Clean Git working tree for release creation.
- Blue and Green containers provisioned.
- Nginx running.
- Application containers connected to the Nginx Docker network.
- Target container configured with the intended release version.

## 2. Build Release

Run: bash scripts/build-release.sh

The script derives the image tag from the current Git commit.

Example naming convention: zero-downtime-api:release-<12-character-git-sha>

The builder adds OCI metadata and verifies the source revision.

## 3. Provision Target

The deployment script does not provision containers.

The target must already have the expected container name, Docker network connectivity, healthy status and expected application version.

## 4. Deploy

Green:

bash scripts/deploy.sh green release-<12-character-git-sha>

Blue:

bash scripts/deploy.sh blue release-<12-character-git-sha>

Replace the placeholder with the actual release tag.

## 5. Verification Settings

Default production verification base URL: http://localhost:8080

The script appends /version to the configured base URL.

Supported variables:

- VERIFY_URL: Verification base URL.
- VERIFY_ATTEMPTS: Attempts, default 15.
- VERIFY_INTERVAL: Seconds between attempts, default 2.

## 6. Verify Production

Run curl -fsS http://localhost:8080/version.

Run curl -fsS http://localhost:8080/health.

Inspect containers using docker ps.

Inspect the active upstream using cat nginx/upstream.conf.

## 7. CI Workflow

GitHub Actions runs tests and validates Docker builds on pushes and pull requests targeting main.

It does not automatically provision containers or deploy to production.
