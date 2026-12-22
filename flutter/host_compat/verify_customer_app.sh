#!/usr/bin/env sh
# Adds takemyhelp_maps to a throwaway copy of the customer app and checks that it resolves, analyses and
# passes the app's tests plus ours. The application repository is only read.
# Usage: sh flutter/host_compat/verify_customer_app.sh <path to helper-app> <empty work dir> [--apk]
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
package="$(cd "$here/../takemyhelp_maps" && pwd)"
host="$1"
mkdir -p "$2"
work="$(cd "$2" && pwd)"
# Windows tools need a drive path in pubspec.yaml.
command -v cygpath >/dev/null 2>&1 && package="$(cygpath -m "$package")"

[ -d "$work/mobile" ] || git -C "$host" --no-optional-locks archive HEAD mobile | tar -x -C "$work"
cd "$work/mobile/customer_app"
if ! grep -q '^  takemyhelp_maps:' pubspec.yaml; then
  sed -i "s#^dependencies:\r\{0,1\}\$#dependencies:\n  takemyhelp_maps:\n    path: $package#" pubspec.yaml
  printf '\ndependency_overrides:\n  takemyhelp_maps_host:\n    path: ../packages/takemyhelp_maps_host\n' >> pubspec.yaml
fi
cp "$here/maps_package_integration_test.dart" test/

flutter pub get
flutter analyze
flutter test
if [ "${3:-}" = "--apk" ]; then flutter build apk --debug; fi
echo "customer app compatibility: passed"
