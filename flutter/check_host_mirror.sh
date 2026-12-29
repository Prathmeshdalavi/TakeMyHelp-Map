#!/usr/bin/env sh
# Fails when the mirrored host contract differs from the main application's copy.
# Usage: sh flutter/check_host_mirror.sh <path to helper-app>
set -eu
here="$(cd "$(dirname "$0")" && pwd)/takemyhelp_maps_host"
host="$1/mobile/packages/takemyhelp_maps_host"
diff -r --strip-trailing-cr "$here/lib" "$host/lib"
diff --strip-trailing-cr "$here/pubspec.yaml" "$host/pubspec.yaml"
echo "host contract mirror is up to date"
