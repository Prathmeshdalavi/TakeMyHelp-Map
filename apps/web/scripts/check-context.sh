#!/usr/bin/env sh
# Proves that .dockerignore keeps credential files out of the build context. Plants empty stand-ins in a
# temporary folder, builds from it and lists what arrived.
# Usage: sh apps/web/scripts/check-context.sh
set -eu
root="$(cd "$(dirname "$0")/../../.." && pwd)"
context="$(mktemp -d)"
image="maps-context-check:$$"
trap 'rm -rf "$context"; docker rmi "$image" >/dev/null 2>&1 || true' EXIT
cp "$root/.dockerignore" "$context/"

mkdir -p "$context/apps/web/src" "$context/apps/web/secrets" "$context/secrets"
for name in .env .env.local .env.production .npmrc .netrc .git-credentials private.key server.pem \
  AuthKey.p8 store.p12 cert.pfx release.jks release.keystore app.mobileprovision id_rsa id_ed25519 \
  local.properties key.properties Secrets.xcconfig google-services.json GoogleService-Info.plist \
  my-service-account-1.json service_account.json serviceAccountKey.json \
  application_default_credentials.json client_secret_1.json; do
  : >"$context/$name"
  : >"$context/apps/web/$name"
done
: >"$context/secrets/value"
: >"$context/apps/web/secrets/value"
# These two must arrive, which shows the listing is real.
: >"$context/apps/web/.env.example"
: >"$context/apps/web/src/allowed.txt"

printf 'FROM nginx:1.30-alpine\nCOPY . /context\n' | docker build -q -t "$image" -f - "$context" >/dev/null
arrived="$(MSYS_NO_PATHCONV=1 docker run --rm "$image" sh -c 'cd /context && find . -type f | LC_ALL=C sort')"
expected="./.dockerignore
./apps/web/.env.example
./apps/web/src/allowed.txt"
if [ "$arrived" != "$expected" ]; then
  echo "FAIL unexpected build context:"
  echo "$arrived"
  exit 1
fi
echo "ok   no credential files enter the build context"
