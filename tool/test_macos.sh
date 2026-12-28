#!/bin/bash
# Runs all tests on this Mac and reports the result to GitHub as the check
# "macOS" of the current commit. Windows and Linux: .github/workflows/test.yml.
#
# Usage: commit, push, then run tool/test_macos.sh
#
# Written for bash 3.2, the version that comes with macOS.

set -euo pipefail # stop at the first error, instead of going on

# What GitHub gets when the script stops, for whatever reason. Only the last
# lines of main change this to "success".
state=error
description="The test run stopped before the end"

main() {
  cd "$(dirname "${BASH_SOURCE[0]}")/.."
  commit=$(git rev-parse HEAD)
  refuse_if_not_testable

  logs=$(mktemp -d)
  trap finish EXIT # like "finally" in Java: runs however the script ends
  trap interrupted INT TERM HUP

  echo "Testing $commit"
  report pending "The tests are running on the Mac"

  # Both groups run at the same time. "set -m" gives each its own process
  # group, so that finish can stop it with everything it started.
  set -m
  rust_tests &
  rust_group=$!
  flutter_tests &
  flutter_group=$!
  set +m

  local passed=yes
  wait "$rust_group" || passed=no
  wait "$flutter_group" || passed=no
  print_logs

  # The result is only about this commit if nothing changed in the meantime.
  local commit_now changes failed
  commit_now=$(git rev-parse HEAD)
  changes=$(changed_files)
  if [ "$commit_now" != "$commit" ] || [ -n "$changes" ]; then
    description="The code changed during the test run"
    exit 1
  fi

  if [ "$passed" = no ]; then
    failed=$(paste -s -d , "$logs/failed")
    state=failure
    description="Failed: $failed"
    exit 1
  fi

  state=success
  description="All tests passed in $SECONDS seconds"
}

# Only code that is committed and on GitHub can get a result there.
refuse_if_not_testable() {
  local changes
  changes=$(changed_files)
  if [ -n "$changes" ]; then
    echo "Not tested: commit or remove these files first."
    echo "$changes"
    exit 1
  fi
  if ! gh api --silent "repos/{owner}/{repo}/commits/$commit"; then
    echo "Not tested: GitHub does not have commit $commit. Push it first."
    exit 1
  fi
}

changed_files() {
  git status --porcelain --untracked-files=all
}

rust_tests() {
  # cargo reads rust-toolchain.toml only inside rust/, so pass its version on.
  local version
  version=$(sed -n 's/^channel = "\(.*\)"/\1/p' rust/rust-toolchain.toml)
  run "cargo test" cargo "+$version" test --manifest-path rust/Cargo.toml
}

# One after the other, because Flutter commands wait for each other. A failure
# does not stop the rest, so that every failure is visible.
flutter_tests() {
  local result=0
  run "flutter pub get" flutter pub get --enforce-lockfile || result=1
  run "flutter analyze" flutter analyze || result=1
  run "flutter test" flutter test || result=1
  run "integration test" flutter test integration_test -d macos || result=1
  return $result
}

# run NAME COMMAND...: keeps the output in a file, so that the two groups do
# not write through each other.
run() {
  local name=$1
  shift
  if "$@" > "$logs/$name.log" 2>&1 < /dev/null; then
    echo "  passed: $name"
  else
    echo "  FAILED: $name"
    echo "$name" >> "$logs/failed"
    return 1
  fi
}

print_logs() {
  local log
  for log in "$logs"/*.log; do
    echo
    echo "===== $(basename "$log" .log) ====="
    cat "$log"
  done
}

# report STATE DESCRIPTION: gh uses its own login.
report() {
  gh api --silent --method POST "repos/{owner}/{repo}/statuses/$commit" \
    -f context=macOS -f state="$1" -f description="$2"
}

interrupted() {
  state=error
  description="The test run was interrupted"
  exit 130
}

finish() {
  trap '' INT TERM HUP # a second Ctrl-C must not stop the report
  set +e               # nor may an echo to a terminal that was closed
  stop_group "${rust_group:-}"
  stop_group "${flutter_group:-}"
  rm -rf "$logs"

  echo
  echo "macOS: $state. $description"
  if ! report "$state" "$description"; then
    echo "GitHub did not get this result. Run the script again."
    exit 1
  fi
}

# Does nothing if the group is already finished.
stop_group() {
  if [ -n "$1" ] && kill -TERM -- "-$1" 2> /dev/null; then
    sleep 2
    kill -KILL -- "-$1" 2> /dev/null
  fi
}

# Bash reads a script while running it. Everything is in functions, and this is
# one line, so that a change to this file cannot affect a run.
main; exit
