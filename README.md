# Zero-Downtime CI/CD Pipeline with Automated Rollback

A practical DevOps project demonstrating Blue-Green deployments using FastAPI, Docker, Nginx, Bash and GitHub Actions.

## Features
- FastAPI application with four endpoints.
- Automated tests using Pytest.
- Multi-stage Docker build.
- Non-root container runtime.
- Docker health checks.
- Blue-Green deployment architecture.
- Nginx traffic switching.
- Automated deployment verification.
- Automatic rollback on verification failure.
- Git commit-addressed release images.
- OCI image metadata.
- GitHub Actions CI pipeline.

## Technology Stack
- Python and FastAPI
- Uvicorn
- Docker
- Nginx
- Bash
- Git and GitHub
- GitHub Actions
- Pytest

## Architecture

Users access Nginx through port 8080. Nginx forwards requests to the active Blue or Green application container.

Only one slot receives production traffic at a time.

## API Endpoints

| Endpoint | Purpose |
|---|---|
| / | Application information |
| /health | Health response |
| /ready | Readiness response |
| /version | Application version |

## Repository Structure

- app/: FastAPI application
- tests/: API tests
- nginx/: Nginx configuration
- scripts/: Release and deployment scripts
- docs/: Project documentation
- .github/workflows/: CI pipeline

## Local Development

Create a virtual environment using python3 -m venv .venv.

Activate it using source .venv/bin/activate.

Install dependencies using python -m pip install -r requirements-dev.txt.

Run tests using pytest -v.

Run the API using uvicorn app.main:app --host 0.0.0.0 --port 8000.

## Release

Run bash scripts/build-release.sh.

The builder requires a clean Git working tree and creates an image tagged using the current Git commit SHA. It adds OCI source and revision labels and verifies the source revision.

## Deployment

The target Blue or Green container must already exist and be healthy.

Example: bash scripts/deploy.sh green release-<git-sha>

The deployment script verifies target health and version, switches the Nginx upstream, reloads Nginx and checks production traffic.

## Rollback

If production verification fails, the script restores the previous upstream configuration, validates it, reloads Nginx and verifies recovery.

## CI

GitHub Actions runs automated tests and validates the Docker image build. Production deployment is performed separately.

## Security

The application runs as a non-root user. The hardened Green release container additionally uses a read-only root filesystem, dropped capabilities, no-new-privileges, CPU and memory limits, and restricted temporary storage.

## Limitations

- Containers must be provisioned before deployment.
- The deployment script switches traffic; it does not provision containers.
- Local image-tag protection does not guarantee remote registry immutability.
- Readiness currently does not check external dependencies.
- Graceful reload does not guarantee that every request succeeds.
- CI does not automatically deploy to production.
