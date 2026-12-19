#!/usr/bin/env bash
set -euo pipefail

TARGET_COMMIT=${1:?Usage: rollback.sh <commit-sha>}
PROJECT_DIR=${2:-.}

log() { echo '[rollback]' "$@"; }
die() { log 'ERROR:' "$@" >&2; exit 1; }

cleanup() {
  local rc=$?
  if [ $rc -ne 0 ]; then
    log 'ERROR: Rollback failed with exit code' $rc
    exit $rc
  fi
}
trap cleanup EXIT

log 'Starting rollback to commit:' "${TARGET_COMMIT}"
log 'Project directory:' "${PROJECT_DIR}"

if [[ ! -d "${PROJECT_DIR}" ]]; then
  die 'Project directory does not exist:' "${PROJECT_DIR}"
fi
cd "${PROJECT_DIR}"

if ! command -v git >/dev/null 2>&1; then
  die 'git is not installed or not available in PATH'
fi

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  die 'Directory is not a git repository:' "${PROJECT_DIR}"
fi

UNCOMMITTED=$(git status --porcelain 2>/dev/null || true)
if [[ -n "${UNCOMMITTED}" ]]; then
  log 'WARNING: Uncommitted changes detected. Consider committing or stashing first.'
  git status --short
fi

log 'Fetching latest refs from origin...'
git fetch origin || log 'WARNING: fetch failed; using local refs'

if git rev-parse --verify "${TARGET_COMMIT}" >/dev/null 2>&1; then
  log 'Checking out:' "${TARGET_COMMIT}"
  git checkout "${TARGET_COMMIT}" || die 'Failed to checkout target commit'
else
  log 'Target commit not reachable in shallow history; attempting deep fetch...'
  git fetch --unshallow >/dev/null 2>&1 || git fetch --tags --force >/dev/null 2>&1 || true
  git checkout "${TARGET_COMMIT}" || die 'Failed to checkout target commit after fetch'
fi

log 'Installing dependencies...'
if [[ -f package-lock.json ]]; then
  npm ci --ignore-scripts || die 'npm ci failed'
elif [[ -f package.json ]]; then
  npm install --ignore-scripts || die 'npm install failed'
else
  log 'No package.json found; skipping dependency installation'
fi

log 'Rollback to' "${TARGET_COMMIT}" 'completed successfully'
log 'Run npm start to launch the application'
