#!/usr/bin/env bats

load 'test_helper'

setup() {
  engine_setup
}

teardown() {
  engine_teardown
}

@test "prints usage and exits 0 with -h" {
  fake_path jq podman
  run "$BUILD_IMAGE" -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: $BUILD_IMAGE"* ]]
}

@test "errors when jq is not installed" {
  fake_path podman
  run "$BUILD_IMAGE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"jq is not installed"* ]]
}

@test "errors when no container engine is installed" {
  fake_path jq
  run "$BUILD_IMAGE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"neither Podman nor Docker"* ]]
}

@test "prefers podman when both engines are present" {
  fake_path jq podman docker
  cd "$(mktemp -d)"
  cp "$REPO_ROOT/config.json" config.json
  run "$BUILD_IMAGE"
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == podman\ build* ]]
}

@test "falls back to docker when podman is absent" {
  fake_path jq docker
  cd "$(mktemp -d)"
  cp "$REPO_ROOT/config.json" config.json
  run "$BUILD_IMAGE"
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == docker\ build* ]]
}

@test "honors CONTAINER_ENGINE override" {
  fake_path jq docker
  cd "$(mktemp -d)"
  cp "$REPO_ROOT/config.json" config.json
  export CONTAINER_ENGINE=docker
  run "$BUILD_IMAGE"
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == docker\ build* ]]
}

@test "errors when CONTAINER_ENGINE names a missing binary" {
  fake_path jq docker
  export CONTAINER_ENGINE=podman
  run "$BUILD_IMAGE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"podman"* ]]
  [[ "$output" == *"not installed"* ]]
}

@test "builds with latest defaults when config values are empty" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cp "$REPO_ROOT/config.json" config.json
  run "$BUILD_IMAGE"
  [ "$status" -eq 0 ]
  local log_line
  log_line="$(head -n1 "$ENGINE_LOG")"
  [[ "$log_line" == *"-t rails-box -t rails-box-latest-latest"* ]]
  [[ "$log_line" == *"--build-arg ruby_image_version=latest"* ]]
}

@test "passes version pins from config to the build" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cat > config.json <<'JSON'
{
  "RUBY_IMAGE_VERSION": "3.0.0",
  "RAILS_VERSION": "7.0.0"
}
JSON
  run "$BUILD_IMAGE"
  [ "$status" -eq 0 ]
  local log_line
  log_line="$(head -n1 "$ENGINE_LOG")"
  [[ "$log_line" == *"-t rails-box-3.0.0-7.0.0"* ]]
  [[ "$log_line" == *"--build-arg ruby_image_version=3.0.0"* ]]
}

@test "passes the -p platform flag to the build" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cp "$REPO_ROOT/config.json" config.json
  run "$BUILD_IMAGE" -p linux/amd64
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"--platform linux/amd64"* ]]
}

@test "builds a complete image from --gemfile" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cp "$REPO_ROOT/config.json" config.json
  mkdir -p myapp
  echo "source 'https://rubygems.org'" > myapp/Gemfile
  run "$BUILD_IMAGE" --gemfile myapp/Gemfile
  [ "$status" -eq 0 ]
  local log_line
  log_line="$(head -n1 "$ENGINE_LOG")"
  [[ "$log_line" == *"-t rails-box-myapp"* ]]
  [[ "$log_line" == *"--build-arg app_gemfile=true"* ]]
  [[ "$log_line" == *"--build-arg ruby_image_version=latest"* ]]
  [[ "$log_line" != *"-t rails-box-latest-latest"* ]]
  [[ "$log_line" != *"-t rails-box -t"* ]]
}

@test "honors --name for the complete image tag" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cp "$REPO_ROOT/config.json" config.json
  mkdir -p myapp
  echo "source 'https://rubygems.org'" > myapp/Gemfile
  run "$BUILD_IMAGE" --gemfile myapp/Gemfile --name custom
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"-t rails-box-custom"* ]]
}

@test "accepts --gemfile=PATH" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cp "$REPO_ROOT/config.json" config.json
  mkdir -p myapp
  echo "source 'https://rubygems.org'" > myapp/Gemfile
  run "$BUILD_IMAGE" --gemfile=myapp/Gemfile
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"-t rails-box-myapp"* ]]
}

@test "errors when --gemfile points to a missing file" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cp "$REPO_ROOT/config.json" config.json
  run "$BUILD_IMAGE" --gemfile nope/Gemfile
  [ "$status" -eq 1 ]
  [[ "$output" == *"Gemfile not found"* ]]
}

@test "errors when --name is given without --gemfile" {
  fake_path jq podman
  run "$BUILD_IMAGE" --name foo
  [ "$status" -eq 1 ]
  [[ "$output" == *"--name requires --gemfile"* ]]
}

@test "prints usage with --help" {
  fake_path jq podman
  run "$BUILD_IMAGE" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: $BUILD_IMAGE"* ]]
}

@test "errors when --gemfile is missing its argument" {
  fake_path jq podman
  run "$BUILD_IMAGE" --gemfile
  [ "$status" -eq 1 ]
  [[ "$output" == *"requires an argument"* ]]
}

@test "errors when config.json is missing" {
  fake_path jq podman
  cd "$(mktemp -d)"
  run "$BUILD_IMAGE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"config.json not found"* ]]
}

@test "errors on an invalid option" {
  fake_path jq podman
  run "$BUILD_IMAGE" -x
  [ "$status" -eq 1 ]
  [[ "$output" == *"Invalid option"* ]]
}

@test "errors when -p is missing its argument" {
  fake_path jq podman
  run "$BUILD_IMAGE" -p
  [ "$status" -eq 1 ]
  [[ "$output" == *"requires an argument"* ]]
}
