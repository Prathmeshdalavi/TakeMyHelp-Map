#!/usr/bin/env sh
# Release check of the server image: only the remote, no env or key files, no build variables, and not a
# CI validation build. Run it on every image before deploying it.
# Usage: sh apps/web/scripts/check-image.sh <image> [--allow-ci]
# --allow-ci is for CI's own credential-free image. Exit 3 means: a CI image, not releasable.
set -eu
image="$1"
mode="${2:-}"
case "$mode" in '' | --allow-ci) ;; *) echo "unknown option: $mode"; exit 2 ;; esac
# A missing image or a stopped daemon must fail here, not pass the checks below with no output.
docker image inspect "$image" >/dev/null

files="$(MSYS_NO_PATHCONV=1 docker run --rm "$image" sh -c \
  'find / -xdev -type f \( -name ".env*" -o -name local.properties -o -name "*.xcconfig" -o -name key.properties -o -name "*.jks" -o -name "*.keystore" \) 2>/dev/null; find /usr/share/nginx/html -type f ! -path "*/assets/*" ! -name remoteEntry.js; test ! -e /app || echo /app')"
[ -z "$files" ] || { echo "FAIL unexpected files in the image:"; echo "$files" | sort -u; exit 1; }
echo "ok   no env, key or build files"

if [ "$mode" != --allow-ci ]; then
  label="$(docker image inspect --format '{{ index .Config.Labels "com.takemyhelp.maps.ci-build" }}' "$image")"
  # The label can be overridden at build time, so the bundle itself is checked as well.
  placeholder="$(MSYS_NO_PATHCONV=1 docker run --rm "$image" sh -c \
    'grep -rl ci-build-only /usr/share/nginx/html || [ $? -eq 1 ]')"
  if [ -n "$label" ] || [ -n "$placeholder" ]; then
    echo "FAIL this is a CI validation image and must not be released"
    exit 3
  fi
  echo "ok   not a CI validation image"
fi

# Prints only the fact, so that a value can never reach the log.
if { docker history --no-trunc "$image"; docker inspect --format '{{json .Config.Env}}' "$image"; } |
  # The CI flag's own name is expected: it is how the label is set.
  sed 's/MAPS_CI_BUILD//g' | grep -E 'VITE_|MAPS_|AIza' >/dev/null; then
  echo "FAIL build variables are recorded in the image history or environment"
  exit 1
fi
echo "ok   no build variables in history or environment"
