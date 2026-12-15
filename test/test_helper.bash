# Shared helpers for the rails-box test suite.

# Absolute paths to the scripts under test.
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_IMAGE="$REPO_ROOT/build-image"
RAILS_BOX="$REPO_ROOT/rails-box"
MAKE_GEMFILE="$REPO_ROOT/make_gemfile.rb"
FAKE_BIN="$REPO_ROOT/test/bin"

# Build a fully hermetic PATH: symlinks to the given fake binaries plus the real
# core tools the scripts/tests need. No system directories are added, so the
# fake jq/engines fully control resolution (real docker/podman/jq never leak in).
fake_path() {
  local tmp bin tool path
  tmp="$(mktemp -d)"
  for bin in "$@"; do
    ln -s "$FAKE_BIN/$bin" "$tmp/$bin"
  done
  for tool in mktemp mkdir cp cat head sed grep rm dirname basename readlink; do
    path="$(command -v "$tool" 2>/dev/null || true)"
    [ -n "$path" ] && ln -s "$path" "$tmp/$tool"
  done
  export PATH="$tmp"
}

# Fresh log + cleared control variables before each test.
engine_setup() {
  ENGINE_LOG="$(mktemp)"
  export ENGINE_LOG
  unset CONTAINER_ENGINE INSPECT_EXIT RUN_EXIT BUILD_EXIT 2>/dev/null || true
}

engine_teardown() {
  rm -f "$ENGINE_LOG"
  unset ENGINE_LOG CONTAINER_ENGINE INSPECT_EXIT RUN_EXIT BUILD_EXIT 2>/dev/null || true
}

# Skip the current test when ruby is unavailable (make_gemfile tests only).
require_ruby() {
  if ! command -v ruby &> /dev/null; then
    skip "ruby is not installed"
  fi
}

# Create a throwaway "repo" — a copy of rails-box plus its sibling files — so a
# test can control config.json. Echoes the directory. The script is copied (not
# symlinked) so its script_dir resolution points at the fake repo.
fake_repo() {
  local dir
  dir="$(mktemp -d)"
  cp -p "$REPO_ROOT/rails-box" "$dir/rails-box"
  cp "$REPO_ROOT/make_gemfile.rb" "$dir/make_gemfile.rb"
  cp "$REPO_ROOT/Dockerfile" "$dir/Dockerfile"
  cp "$REPO_ROOT/config.json" "$dir/config.json"
  echo "$dir"
}
