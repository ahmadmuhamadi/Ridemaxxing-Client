#!/usr/bin/env bash
# Runs every test in test/ (any file matching test/**/*_test.dart).
#
# Usage:
#   scripts/test.sh                      # run all tests
#   scripts/test.sh --coverage           # also write coverage/lcov.info
#   scripts/test.sh test/foo_test.dart   # run a subset (paths or dirs)
#   scripts/test.sh --name "expands"     # run tests whose name matches
#
# Any argument is forwarded to `flutter test`, so new test files are
# picked up automatically: just name them *_test.dart and put them in test/.
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v flutter >/dev/null 2>&1; then
  echo "error: flutter not found on PATH" >&2
  exit 127
fi

shopt -s globstar nullglob
tests=(test/**/*_test.dart)
if [ ${#tests[@]} -eq 0 ]; then
  echo "No *_test.dart files found in test/." >&2
  exit 1
fi

echo "Found ${#tests[@]} test file(s):"
printf '  %s\n' "${tests[@]}"
echo

flutter pub get >/dev/null 2>&1 || flutter pub get  # re-run loudly on failure
flutter test --no-pub --reporter expanded "$@"
