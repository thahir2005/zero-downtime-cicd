# Rollback Guide

## 1. Purpose

The deployment script implements automatic rollback when post-deployment verification fails.

It restores the previous Nginx upstream and checks whether production returns to the previous version.

## 2. Rollback Triggers

Rollback is invoked when:

- Nginx configuration validation fails after the upstream change.
- Nginx reload fails after the upstream change.
- Production version verification fails within the configured attempts.

## 3. Rollback Procedure

1. Restore the saved upstream configuration.
2. Validate it using nginx -t.
3. Reload Nginx.
4. Request the production /version endpoint.
5. Compare the response with the previous version.
6. Report success only after recovery is observed.

If rollback cannot be verified, the script reports a critical failure and exits with status 2.

## 4. Failure Injection

A version mismatch can be simulated using a verification endpoint that returns a different version from the expected target.

Example:

VERIFY_URL=http://localhost:18081 bash scripts/deploy.sh blue blue-v1

The verification URL must be a base URL because the script appends /version.

## 5. Recovery Verification

Inspect:

- cat nginx/upstream.conf
- curl -fsS http://localhost:8080/version
- docker ps

Confirm that the previous backend is active and production returns its previous version.

## 6. Limitations

Rollback depends on the previous backend remaining available and healthy.

The implementation restores the previous Nginx configuration. It does not rebuild an image or recreate a failed container.

Successful local testing does not guarantee recovery from every failure or that no request can fail during deployment.
