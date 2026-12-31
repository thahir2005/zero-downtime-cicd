# Architecture

## 1. Overview

The project uses Blue-Green deployment architecture with two application containers behind an Nginx reverse proxy.

## 2. Components

### FastAPI

The application exposes four endpoints:

- /: Application information.
- /health: Health response.
- /ready: Readiness response.
- /version: Application name and version.

APP_VERSION determines the application release version.

### Application Slots

- Blue: zero-downtime-blue
- Green: zero-downtime-green

Both containers connect to the Docker network used by Nginx.

The deployment script requires the target to be healthy and return the expected version.

### Nginx

Nginx receives production requests on port 8080.

The upstream configuration selects either blue:8000 or green:8000.

### Release Builder

scripts/build-release.sh:

1. Checks Git working tree cleanliness.
2. Reads the current commit SHA.
3. Creates a commit-addressed image tag.
4. Refuses to overwrite an existing local tag.
5. Builds the Docker image.
6. Adds OCI metadata.
7. Verifies the image revision.

### Deployment Script

scripts/deploy.sh:

1. Validates the deployment target.
2. Checks target health.
3. Checks target version.
4. Backs up the current upstream.
5. Identifies the previous backend and version.
6. Updates the Nginx upstream.
7. Validates and reloads Nginx.
8. Verifies production traffic.
9. Restores the previous upstream if verification fails.

## 3. Request Flow

Client -> Nginx port 8080 -> Active Upstream -> Blue or Green -> FastAPI.

## 4. Deployment Flow

Release image -> Target container provisioned -> Health check -> Version verification -> Backup previous upstream -> Switch traffic -> Validate Nginx -> Reload -> Verify production -> Success or rollback.

## 5. Design Decisions

Blue-Green deployment allows the inactive slot to be checked before traffic is switched.

Version verification ensures the intended release is serving requests.

Nginx validation reduces the risk of activating invalid configuration.

The previous upstream configuration is preserved for rollback.

## 6. Architectural Boundaries

This is a local deployment demonstration.

Container provisioning and image distribution are separate from the traffic-switching script.

The project does not currently implement an orchestrator, automatic container replacement or external dependency-aware readiness checks.
