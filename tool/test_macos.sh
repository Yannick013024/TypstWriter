#!/bin/bash
# Runs all tests on this Mac and reports the result to GitHub as the check
# "macOS" of the current commit. Windows and Linux: .github/workflows/test.yml.
#
# Usage: commit, push, then run tool/test_macos.sh
#
# The tests run in a separate copy of the project, so you can keep working. To
# free its disk space, delete ~/Library/Caches/TypstWriter-macos-tests.
#
# Written for bash 3.2, the version that comes with macOS.

set -euo pipefail # stop at the first error, instead of going on

# The copy is outside the project, because cargo also reads the settings in the
# folders above it. Build output stays there, which makes later runs fast.
folder="$HOME/Library/Caches/TypstWriter-macos-tests"

# macOS opens the app where the user last left its window, such as in half of the
# screen. The tests need its first size, so this setting is on during the run.
app=io.github.yannick013024.typstwriter
ignore_last_place=ApplePersistenceIgnoreState

# What GitHub gets when the script stops, for whatever reason. Only the last
# lines of main change this to "success".
state=error
description="The test run stopped before the end"

main() {
  # A git alias can pass on variables such as GIT_WORK_TREE. They would send the
  # git commands below to another folder, so remove them all.
  unset $(git rev-parse --local-env-vars)
  cd "$(dirname "${BASH_SOURCE[0]}")/.."
  commit=$(git rev-parse HEAD)
  refuse_if_not_on_github
  refuse_other_flutter_version
  refuse_second_run
  prepare_copy
  cd "$folder/copy"

  logs=$(mktemp -d)
  trap finish EXIT # like "finally" in Java: runs however the script ends
  trap interrupted INT TERM HUP PIPE # PIPE: the reader of our output is gone

  echo "Testing $commit"
  warn_if_locked
  defaults write "$app" "$ignore_last_place" -bool YES
  report pending "The tests are running on the Mac"

  # "set -m" gives the tests their own process group, so that finish can stop
  # them together with everything they started.
  set -m
  all_tests &
  tests=$!
  set +m

  while kill -0 "$tests" 2> /dev/null; do # as long as the tests are running
    if [ "$SECONDS" -gt 3600 ]; then
      description="Stopped after 60 minutes"
      exit 1
    fi
    sleep 1
  done

  local passed=yes failed
  wait "$tests" || passed=no
  print_logs

  if [ "$passed" = no ]; then
    failed=$(paste -s -d , "$logs/failed")
    state=failure
    description="Failed: $failed"
    exit 1
  fi
  state=success
  description="All tests passed in $SECONDS seconds"
}

refuse() {
  echo "Not tested: $1"
  exit 1
}

refuse_if_not_on_github() {
  local changes answer
  changes=$(git status --porcelain --untracked-files=all)
  if [ -n "$changes" ]; then
    refuse "commit or remove these files first.
$changes"
  fi

  if ! answer=$(gh api --silent "repos/{owner}/{repo}/commits/$commit" 2>&1); then
    case "$answer" in
      *"No commit found"*) refuse "commit $commit is not on GitHub. Push it first." ;;
      *) refuse "asking GitHub about commit $commit failed.
$answer" ;;
    esac
  fi
}

refuse_other_flutter_version() {
  local workflow=.github/workflows/test.yml expected installed
  expected=$(sed -n 's/^ *FLUTTER_VERSION: *//p' "$workflow") || true
  installed=$(flutter --version --machine |
    sed -n 's/.*"frameworkVersion": "\(.*\)".*/\1/p') || true
  if [ -z "$expected" ]; then
    refuse "there is no FLUTTER_VERSION in $workflow."
  fi
  if [ "$installed" != "$expected" ]; then
    refuse "$workflow expects Flutter $expected, but this Mac has ${installed:-none}."
  fi
}

# The lock belongs to open file number 9. macOS releases it when this script and
# its commands have ended, also after a crash.
refuse_second_run() {
  mkdir -p "$folder"
  exec 9> "$folder/lock"
  lockf -s -t 0 9 || refuse "another run is still busy. Try again when it is finished."
}

# macOS slows the app down behind a locked screen, so the speed tests then fail.
warn_if_locked() {
  local locked
  locked=$(ioreg -n Root -d1 -a | sed -n '/CGSSessionScreenIsLocked/{n;p;}') || true
  case "$locked" in
    *true*) echo "WARNING: the screen is locked. The speed tests will be too slow." ;;
  esac
}

# Gives the copy exactly the files of the commit. If that fails, for example
# because the copy does not exist, it starts again with a new copy.
prepare_copy() {
  if ! reset_copy 2> /dev/null; then
    echo "Making a new copy in $folder. This run takes a few minutes longer."
    rm -rf "$folder/copy"
    git clone --quiet --shared --no-checkout \
      "$(git rev-parse --path-format=absolute --git-common-dir)" "$folder/copy"
    git_in_copy remote set-url origin "$(git remote get-url origin)"
    reset_copy
  fi
}

# Removes everything that is not in the commit, except the build output. -x also
# removes ignored files, so first ask git itself in which folder it would work.
# That must be the copy (-ef: the same folder), and not a link to elsewhere (-L).
# Its .git must be a real folder (-d), because a link or a file there can point to
# another project, and git would then change the HEAD and index of that project.
reset_copy() {
  local top
  top=$(git_in_copy rev-parse --show-toplevel) &&
    [ "$top" -ef "$folder/copy" ] && [ ! -L "$folder/copy" ] &&
    [ -d "$folder/copy/.git" ] && [ ! -L "$folder/copy/.git" ] &&
    git_in_copy checkout --quiet --force --detach "$commit" &&
    git_in_copy clean --quiet -ffdx -e /build -e /.dart_tool -e /rust/target
}

# --git-dir: without it, git looks for a project in the folders above if the copy
# has none. fsmonitor is a helper of git that would keep running, with our lock.
git_in_copy() {
  git -C "$folder/copy" --git-dir=.git -c core.fsmonitor=false "$@"
}

# Every command runs, also after a failure, so that all failures are visible.
all_tests() {
  local result=0 rust_version rust_tests
  # cargo reads rust-toolchain.toml only inside rust/, so pass its version on.
  rust_version=$(sed -n 's/^channel = "\(.*\)"/\1/p' rust/rust-toolchain.toml)

  # First the packages: --locked and --enforce-lockfile fail if a lock file does
  # not match, and the tests could update it.
  run "cargo fetch" cargo "+$rust_version" fetch --locked --manifest-path rust/Cargo.toml || result=1
  run "flutter pub get" flutter pub get --enforce-lockfile || result=1

  # cargo test runs next to the Flutter commands, which wait for each other.
  run "cargo test" cargo "+$rust_version" test --manifest-path rust/Cargo.toml &
  rust_tests=$!
  run "flutter analyze" flutter analyze || result=1
  run "flutter test" flutter test || result=1
  run "integration test" flutter test integration_test -d macos || result=1
  wait "$rust_tests" || result=1
  return $result
}

# run NAME COMMAND...: keeps the output in a file, so that commands that run at
# the same time do not write through each other.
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
  # Nothing may stop the report: not a second Ctrl-C, and not an echo to a
  # terminal or a program such as tee that is already closed.
  trap '' INT TERM HUP PIPE
  set +e

  # Stops the tests, or does nothing if they are finished. The minus sign before
  # the number means the whole process group.
  if [ -n "${tests:-}" ] && kill -TERM -- "-$tests" 2> /dev/null; then
    sleep 2
    kill -KILL -- "-$tests" 2> /dev/null
  fi
  rm -rf "$logs"
  defaults delete "$app" "$ignore_last_place" 2> /dev/null

  echo
  echo "macOS: $state. $description"
  if ! report "$state" "$description"; then
    echo "GitHub did not get this result. Run the script again."
    exit 1
  fi
}

# Bash reads a script while running it. Everything is in functions, and this is
# one line, so that a change to this file cannot affect a run.
main; exit
