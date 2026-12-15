#!/usr/bin/env bats

load 'test_helper'

setup() {
  engine_setup
}

teardown() {
  engine_teardown
}

@test "prints build usage with -h" {
  run "$RAILS_BOX" build -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: $RAILS_BOX build"* ]]
}

@test "prints build usage with --help" {
  run "$RAILS_BOX" build --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: $RAILS_BOX build"* ]]
}

@test "errors when jq is not installed" {
  fake_path podman
  run "$RAILS_BOX" build
  [ "$status" -eq 1 ]
  [[ "$output" == *"jq is not installed"* ]]
}

@test "errors when no container engine is installed" {
  fake_path jq
  run "$RAILS_BOX" build
  [ "$status" -eq 1 ]
  [[ "$output" == *"neither Podman nor Docker"* ]]
}

@test "prefers podman when both engines are present" {
  fake_path jq podman docker
  cd "$(mktemp -d)"
  run "$RAILS_BOX" build
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == podman\ build* ]]
}

@test "falls back to docker when podman is absent" {
  fake_path jq docker
  cd "$(mktemp -d)"
  run "$RAILS_BOX" build
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == docker\ build* ]]
}

@test "honors CONTAINER_ENGINE override" {
  fake_path jq docker
  cd "$(mktemp -d)"
  export CONTAINER_ENGINE=docker
  run "$RAILS_BOX" build
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == docker\ build* ]]
}

@test "errors when CONTAINER_ENGINE names a missing binary" {
  fake_path jq docker
  export CONTAINER_ENGINE=podman
  run "$RAILS_BOX" build
  [ "$status" -eq 1 ]
  [[ "$output" == *"podman"* ]]
  [[ "$output" == *"not installed"* ]]
}

@test "builds with the repo default config" {
  fake_path jq podman
  cd "$(mktemp -d)"
  run "$RAILS_BOX" build
  [ "$status" -eq 0 ]
  local log_line
  log_line="$(head -n1 "$ENGINE_LOG")"
  [[ "$log_line" == *"-t rails-box -t rails-box-4.0.10-8.1.4.1"* ]]
  [[ "$log_line" == *"--build-arg ruby_image_version=4.0.10"* ]]
  [[ "$log_line" == *"--build-arg rails_version=8.1.4.1"* ]]
}

@test "uses a config.json in the current directory" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cat > config.json <<'JSON'
{
  "RUBY_IMAGE_VERSION": "3.0.0",
  "RAILS_VERSION": "7.0.0"
}
JSON
  run "$RAILS_BOX" build
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"-t rails-box-3.0.0-7.0.0"* ]]
}

@test "reads a config file via --config" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cat > myconf.json <<'JSON'
{
  "RUBY_IMAGE_VERSION": "3.1.0",
  "RAILS_VERSION": "7.1.0"
}
JSON
  run "$RAILS_BOX" build --config myconf.json
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"-t rails-box-3.1.0-7.1.0"* ]]
}

@test "--ruby_version and --rails_version override the config" {
  fake_path jq podman
  cd "$(mktemp -d)"
  run "$RAILS_BOX" build --ruby_version 3.2.0 --rails_version 7.1.0
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"-t rails-box-3.2.0-7.1.0"* ]]
}

@test "a CLI flag overrides the config file value" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cat > config.json <<'JSON'
{
  "RUBY_IMAGE_VERSION": "3.0.0",
  "RAILS_VERSION": "7.0.0"
}
JSON
  run "$RAILS_BOX" build --ruby_version 3.3.0
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"-t rails-box-3.3.0-7.0.0"* ]]
}

@test "empty config values default to latest" {
  fake_path jq podman
  cd "$(mktemp -d)"
  cat > config.json <<'JSON'
{
  "RUBY_IMAGE_VERSION": "",
  "RAILS_VERSION": ""
}
JSON
  run "$RAILS_BOX" build
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"-t rails-box-latest-latest"* ]]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"--build-arg ruby_image_version=latest"* ]]
}

@test "errors when the config file is not found" {
  fake_path jq podman
  run "$RAILS_BOX" build --config /nonexistent/config.json
  [ "$status" -eq 1 ]
  [[ "$output" == *"config file not found"* ]]
}

@test "passes the -p platform flag to the build" {
  fake_path jq podman
  cd "$(mktemp -d)"
  run "$RAILS_BOX" build -p linux/amd64
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"--platform linux/amd64"* ]]
}

@test "builds a complete image from --gemfile" {
  fake_path jq podman
  cd "$(mktemp -d)"
  mkdir -p myapp
  echo "source 'https://rubygems.org'" > myapp/Gemfile
  run "$RAILS_BOX" build --gemfile myapp/Gemfile
  [ "$status" -eq 0 ]
  local log_line
  log_line="$(head -n1 "$ENGINE_LOG")"
  [[ "$log_line" == *"-t rails-box-myapp"* ]]
  [[ "$log_line" == *"--build-arg app_gemfile=true"* ]]
  [[ "$log_line" != *"-t rails-box -t"* ]]
  [[ "$log_line" != *"-t rails-box-4.0.10-8.1.4.1"* ]]
}

@test "honors --name for the complete image tag" {
  fake_path jq podman
  cd "$(mktemp -d)"
  mkdir -p myapp
  echo "source 'https://rubygems.org'" > myapp/Gemfile
  run "$RAILS_BOX" build --gemfile myapp/Gemfile --name custom
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"-t rails-box-custom"* ]]
}

@test "accepts --gemfile=PATH" {
  fake_path jq podman
  cd "$(mktemp -d)"
  mkdir -p myapp
  echo "source 'https://rubygems.org'" > myapp/Gemfile
  run "$RAILS_BOX" build --gemfile=myapp/Gemfile
  [ "$status" -eq 0 ]
  [[ "$(head -n1 "$ENGINE_LOG")" == *"-t rails-box-myapp"* ]]
}

@test "errors when --gemfile points to a missing file" {
  fake_path jq podman
  run "$RAILS_BOX" build --gemfile nope/Gemfile
  [ "$status" -eq 1 ]
  [[ "$output" == *"Gemfile not found"* ]]
}

@test "errors when --name is given without --gemfile" {
  fake_path jq podman
  run "$RAILS_BOX" build --name foo
  [ "$status" -eq 1 ]
  [[ "$output" == *"--name requires --gemfile"* ]]
}

@test "errors when --gemfile is missing its argument" {
  fake_path jq podman
  run "$RAILS_BOX" build --gemfile
  [ "$status" -eq 1 ]
  [[ "$output" == *"requires an argument"* ]]
}

@test "errors when --config is missing its argument" {
  fake_path jq podman
  run "$RAILS_BOX" build --config
  [ "$status" -eq 1 ]
  [[ "$output" == *"requires an argument"* ]]
}

@test "errors on an invalid option" {
  fake_path jq podman
  run "$RAILS_BOX" build -x
  [ "$status" -eq 1 ]
  [[ "$output" == *"Invalid option"* ]]
}

@test "errors when -p is missing its argument" {
  fake_path jq podman
  run "$RAILS_BOX" build -p
  [ "$status" -eq 1 ]
  [[ "$output" == *"requires an argument"* ]]
}
