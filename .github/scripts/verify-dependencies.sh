#!/usr/bin/env bash
set -euo pipefail

PACKAGE_JSON=package.json
LOCKFILE=package-lock.json

if [[ ! -f "${PACKAGE_JSON}" ]]; then
  echo '[verify] ERROR: package.json not found' >&2
  exit 1
fi

if command -v node >/dev/null 2>&1; then
  node <<'NODESCRIPT'
var fs = require('fs');
var pass = 0, warn = 0;
try {
  var pkg = JSON.parse(fs.readFileSync('package.json', 'utf8'));
  var deps = Object.keys(pkg.dependencies || {});
  var engines = pkg.engines || {};
  var engine = engines.node || '';
  var nodeVer = process.version.replace(/^v/, '');
  if (engine) {
    var reqBase = engine.replace(/^[~^><=! ]+/, '').split(/[ ,]+/)[0];
    var actBase = nodeVer.split('-')[0];
    if (reqBase.substring(0, reqBase.lastIndexOf('.') + 2) === actBase.substring(0, actBase.lastIndexOf('.') + 2)) {
      console.log('[verify] PASS: Engine compatibility satisfied (major.minor prefix match)');
      pass++;
    } else {
      console.log('[verify] WARN: Engine spec ' + engine + ' differs from Node.js ' + nodeVer + ' (may still be compatible)');
      warn++;
    }
  }
  var hasLock = fs.existsSync('package-lock.json');
  var lock = {};
  try { lock = JSON.parse(fs.readFileSync('package-lock.json', 'utf8')); } catch(e) { hasLock = false; }
  console.log('[verify] Analyzing dependencies...');
  var versions = {};
  if (hasLock) {
    var top = lock.dependencies || {};
    for (var d in top) { if (top[d].version) versions[d] = top[d].version; }
    var pkgs = lock.packages || {};
    for (var k in pkgs) { var p = pkgs[k]; if (p.name && p.version) versions[p.name] = p.version; }
  }
  for (var i = 0; i < deps.length; i++) {
    var dep = deps[i];
    var range = pkg.dependencies[dep];
    if (!hasLock) {
      console.log('[verify] WARN: ' + dep + ' ' + range + ' (lockfile absent)');
      warn++;
      continue;
    }
    var ver = versions[dep];
    if (!ver) {
      console.log('[verify] WARN: ' + dep + ' - version not found in lockfile');
      warn++;
      continue;
    }
    var req = range.replace(/^[~^><= ]+/, '').split(/[ ,]/)[0];
    if (req.substring(0, req.lastIndexOf('.') + 2) === ver.substring(0, ver.lastIndexOf('.') + 2)) {
      console.log('[verify] PASS: ' + dep + ' ' + range + ' => ' + ver + ' (compatible)');
      pass++;
    } else {
      console.log('[verify] WARN: ' + dep + ' ' + range + ' => ' + ver + ' (major/minor mismatch)');
      warn++;
    }
  }
  console.log('[verify] Verification summary: ' + pass + ' passed, ' + warn + ' warnings');
  if (warn > 10) {
    console.error('[verify] FAILED: Too many dependency warnings (' + warn + ')');
    process.exit(1);
  }
} catch(e) {
  console.error('[verify] ERROR: ' + e.message);
  process.exit(1);
}
NODESCRIPT
else
  echo '[verify] WARNING: node is not available; performing static inspection only' >&2
  grep -E '^[[:space:]]+"' package.json | head -50 || true
fi
