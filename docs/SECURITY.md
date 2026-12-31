# Security Notes

## 1. Non-Root Runtime

The Dockerfile creates a dedicated application account:

- UID: 10001
- GID: 10001

The application does not run as root.

## 2. Multi-Stage Build

The Dockerfile separates dependency installation from the final runtime image.

## 3. Runtime Hardening

The hardened Green release container was configured with:

- Non-root execution.
- Read-only root filesystem.
- All Linux capabilities dropped.
- no-new-privileges.
- Memory limit of 256 MB.
- CPU limit of 0.5.
- Restricted /tmp filesystem with noexec and nosuid.

## 4. Health Checks

The Docker image defines a health check using the /health endpoint.

The deployment script checks Docker health before switching traffic.

## 5. Secrets

The .gitignore excludes .env files and common local development artifacts.

Never commit passwords, API keys, access tokens or private keys.

## 6. Future Improvements

- Container image vulnerability scanning.
- Software bill of materials generation.
- Image signature verification.
- Secret management.
- Network segmentation.
- TLS and certificate management.
- Dependency update automation.
- Runtime security monitoring.
- External dependency-aware readiness checks.

These are future improvements, not implemented features.
