# Rollback Documentation

## Overview
This package contains everything needed to restore the deployed Node.js application to a previous known-good state. Use it whenever a deployment must be reverted quickly and safely.

## Prerequisites
- Node.js >= 18.0.0 (as declared in package.json)
- npm (latest stable)
- git
- Appropriate filesystem permissions for the project directory

## Included Artifacts
- `rollback.sh` — Automated rollback script with input validation and error handling
- `verify-dependencies.sh` — Dependency compatibility checker
- `config-backup/` — Snapshots of package.json, package-lock.json, and environment template
- `ROLLBACK.md` — This documentation
- `rollback-package-*.tar.gz` — Compressed package with SHA256 checksums

## Step-by-Step Rollback Procedure

### Step 1: Obtain the rollback package
Download the latest `rollback-package-*.tar.gz` artifact from the GitHub Actions run (retained for 30 days).

### Step 2: Verify integrity
```bash
sha256sum -c CHECKSUMS.sha256
# Expected: rollback-package-*.tar.gz: OK
```

### Step 3: Extract
```bash
tar xzf rollback-package-*.tar.gz
cd rollback-package-*
```

### Step 4: Verify dependencies
```bash
bash verify-dependencies.sh
```
Address any warnings before proceeding. Critical failures will halt the rollback.

### Step 5: Execute the rollback
Replace `<commit-sha>` with the desired target commit (usually the previous deployment commit):
```bash
bash rollback.sh <commit-sha> /path/to/project-root
```
The script will validate prerequisites, fetch the target commit, hard-reset the repo, and reinstall dependencies from the snapshot lockfile.

### Step 6: Restart services
```bash
npm start
```

### Step 7: Validate the rollback
- Hit the `/health` endpoint and confirm a healthy response.
- Confirm the deployed commit: `git rev-parse HEAD`.
- Run the test suite: `npm test`.
- Review application logs for errors.

## Safety Notes
- The rollback performs a hard reset; ensure uncommitted work is committed/stashed first.
- Populate `.env` from `.env.template` with production credentials before restarting.
- Database migrations are NOT reversed by this package; consult database-specific procedures when applicable.
- Test rollbacks on staging environments whenever possible.

## Troubleshooting
- **Checkout fails**: Ensure the git remote is accessible and the target commit exists.
- **npm ci fails**: Verify Node.js satisfies `engines.node`; use bundled package-lock.json.
- **Port conflicts**: Kill existing listeners (`lsof -ti:3000 | xargs kill -9`) before starting.
- **Permission errors**: Run as the user owning the project directory.

## Support
Contact the engineering team or open an issue linked to the deployment tracking ticket.
