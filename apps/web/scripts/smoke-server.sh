#!/usr/bin/env sh
# Checks a running remote server: what it serves, what it refuses, and its cache headers.
# Usage: sh apps/web/scripts/smoke-server.sh http://localhost:8088
set -eu
base="$1"

status() { curl -s -o /dev/null -w '%{http_code}' "$base$1"; }
header() { curl -sI "$base$1" | tr -d '\r' | grep -i "^$2:" | head -1; }
expect() {
  actual="$(status "$1")"
  [ "$actual" = "$2" ] || { echo "FAIL $1: expected $2, got $actual"; exit 1; }
  echo "ok   $1 -> $2"
}

expect /healthz 200
expect /remoteEntry.js 200
expect / 404
expect /index.html 404
expect /remoteEntry.js.map 404
expect /assets/missing.js 404

header /remoteEntry.js Cache-Control | grep -q 'no-cache' || { echo "FAIL remoteEntry.js must not be cached"; exit 1; }
asset="$(curl -s "$base/remoteEntry.js" | grep -o 'assets/[A-Za-z0-9_.-]*\.js' | head -1)"
expect "/$asset" 200
header "/$asset" Cache-Control | grep -q 'immutable' || { echo "FAIL assets must be immutable"; exit 1; }
header "/$asset" Content-Type | grep -qi 'javascript' || { echo "FAIL wrong content type"; exit 1; }
echo "server checks passed"
