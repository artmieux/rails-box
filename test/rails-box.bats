#!/usr/bin/env bats

load 'test_helper'

setup() {
  engine_setup
}

teardown() {
  engine_teardown
}

@test "prints usage and exits 0 with -h" {
  run "$RAILS_BOX" -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: $RAILS_BOX"* ]]
}

@test "errors when no rails command is provided" {
  run "$RAILS_BOX"
  [ "$status" -eq 1 ]
  [[ "$output" == *"no rails command provided"* ]]
}

@test "errors when neither podman nor docker is installed" {
  fake_path
  run "$RAILS_BOX" console
  [ "$status" -eq 1 ]
  [[ "$output" == *"neither Podman nor Docker"* ]]
}

@test "errors when the image is not found" {
  fake_path podman
  export INSPECT_EXIT=1
  run "$RAILS_BOX" console
  [ "$status" -eq 1 ]
  [[ "$output" == *"not found"* ]]
}

@test "runs the rails command in podman" {
  fake_path podman
  cd "$(mktemp -d)"
  run "$RAILS_BOX" db:migrate
  [ "$status" -eq 0 ]
  [[ "$(sed -n '1p' "$ENGINE_LOG")" == "podman image inspect rails-box" ]]
  [[ "$(sed -n '2p' "$ENGINE_LOG")" =~ ^podman\ run\ --rm\ -it\ -v\ .*:/usr/src\ rails-box\ rails\ db:migrate$ ]]
}

@test "uses the versioned image with -t" {
  fake_path podman
  cd "$(mktemp -d)"
  run "$RAILS_BOX" -t 3.0.0-7.0.0 new myapp
  [ "$status" -eq 0 ]
  [[ "$(sed -n '1p' "$ENGINE_LOG")" == "podman image inspect rails-box-3.0.0-7.0.0" ]]
  [[ "$(sed -n '2p' "$ENGINE_LOG")" =~ ^podman\ run\ --rm\ -it\ -v\ .*:/usr/src\ rails-box-3\.0\.0-7\.0\.0\ rails\ new\ myapp$ ]]
}

@test "falls back to docker when podman is absent" {
  fake_path docker
  cd "$(mktemp -d)"
  run "$RAILS_BOX" console
  [ "$status" -eq 0 ]
  [[ "$(sed -n '1p' "$ENGINE_LOG")" == "docker image inspect rails-box" ]]
}

@test "honors CONTAINER_ENGINE override" {
  fake_path docker
  cd "$(mktemp -d)"
  export CONTAINER_ENGINE=docker
  run "$RAILS_BOX" console
  [ "$status" -eq 0 ]
  [[ "$(sed -n '1p' "$ENGINE_LOG")" == "docker image inspect rails-box" ]]
}

@test "errors when CONTAINER_ENGINE names a missing binary" {
  fake_path podman
  export CONTAINER_ENGINE=docker
  run "$RAILS_BOX" console
  [ "$status" -eq 1 ]
  [[ "$output" == *"docker"* ]]
  [[ "$output" == *"not installed"* ]]
}

@test "errors on an invalid option" {
  run "$RAILS_BOX" -x
  [ "$status" -eq 1 ]
  [[ "$output" == *"Invalid option"* ]]
}

@test "errors when -t is missing its argument" {
  run "$RAILS_BOX" -t
  [ "$status" -eq 1 ]
  [[ "$output" == *"requires an argument"* ]]
}
