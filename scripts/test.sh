#!/usr/bin/env bash
# Checks formatting and code quality, runs all tests, and tries out the released
# app. Developers and GitHub Actions use this same command.
#
# Independent parts run at the same time. The output of a part is only shown
# when it fails.
set -uo pipefail
cd "$(dirname "$0")/.."

case "$(uname -s)" in
  Darwin)
    system=macos
    export FLUTTER_MACOS_ARM64_ONLY=true
    ;;
  Linux) system=linux ;;
  MINGW* | MSYS*) system=windows ;;
  *)
    echo "This system is not supported: $(uname -s)"
    exit 1
    ;;
esac

logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT

# Runs one part: part "name" command...
part() {
  local name=$1
  shift
  if "$@" >"$logs/$name" 2>&1; then
    echo "passed: $name"
  else
    printf 'FAILED: %s\n%s\n' "$name" "$(cat "$logs/$name")"
    return 1
  fi
}

# Cargo reads the Rust version from the folder it is started in.
core() { (cd rust && cargo "$@"); }

release_checks() {
  local display=()
  if [ "$system" = linux ] && [ -z "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    display=(xvfb-run --auto-servernum)
  fi
  ${display[@]+"${display[@]}"} flutter test --no-pub --concurrency=1 --tags release
}

# One after the other, because building the app replaces the Rust library that
# the Dart tests use.
app() {
  part "Dart tests" flutter test --no-pub --exclude-tags release &&
    part "Release app builds" flutter build "$system" --release --no-pub &&
    part "Release app checks" release_checks
}

part "Packages" flutter pub get --enforce-lockfile || exit 1

# Every part runs in a process group of its own. Stopping this script then also
# stops everything a part has started, so that no old build is still busy when
# the next run begins.
set -m
running=()
stop() {
  trap '' INT TERM HUP
  for process in ${running[@]+"${running[@]}"}; do
    kill -TERM -- "-$process" 2>/dev/null
  done
  echo "Stopped before all parts were done."
  exit 1
}
trap stop INT TERM HUP

part "Dart formatting" dart format --output=none --set-exit-if-changed hook lib test &
running+=($!)
part "Dart code quality" flutter analyze --no-pub &
running+=($!)
part "Rust formatting" core fmt --check &
running+=($!)
part "Rust code quality" core clippy --locked --all-targets -- --deny warnings &
running+=($!)
part "Rust tests" core test --locked &
running+=($!)
app &
running+=($!)

result=0
for process in "${running[@]}"; do
  wait "$process" || result=1
done

if [ "$result" -eq 0 ]; then
  echo "All parts passed."
else
  echo "At least one part failed. See FAILED above."
fi
exit "$result"
