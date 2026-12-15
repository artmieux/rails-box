#!/usr/bin/env bats

load 'test_helper'

setup() {
  cd "$(mktemp -d)"
}

@test "writes a Gemfile with source and the rails gem" {
  require_ruby
  echo '{"RUBY_VERSION":"","RAILS_VERSION":""}' > config.json
  run ruby "$MAKE_GEMFILE"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Gemfile created successfully"* ]]
  run grep -q "source 'https://rubygems.org'" Gemfile
  [ "$status" -eq 0 ]
  run grep -q "gem 'rails'" Gemfile
  [ "$status" -eq 0 ]
  run grep -q "ruby '" Gemfile
  [ "$status" -eq 1 ]
}

@test "pins the ruby version in the Gemfile when set" {
  require_ruby
  echo '{"RUBY_VERSION":"3.0.0","RAILS_VERSION":""}' > config.json
  run ruby "$MAKE_GEMFILE"
  [ "$status" -eq 0 ]
  run grep -q "ruby '3.0.0'" Gemfile
  [ "$status" -eq 0 ]
}

@test "pins the rails version in the Gemfile when set" {
  require_ruby
  echo '{"RUBY_VERSION":"","RAILS_VERSION":"7.0.0"}' > config.json
  run ruby "$MAKE_GEMFILE"
  [ "$status" -eq 0 ]
  run grep -q "gem 'rails', '7.0.0'" Gemfile
  [ "$status" -eq 0 ]
}

@test "pins both versions when both are set" {
  require_ruby
  echo '{"RUBY_VERSION":"3.0.0","RAILS_VERSION":"7.0.0"}' > config.json
  run ruby "$MAKE_GEMFILE"
  [ "$status" -eq 0 ]
  run grep -q "ruby '3.0.0'" Gemfile
  [ "$status" -eq 0 ]
  run grep -q "gem 'rails', '7.0.0'" Gemfile
  [ "$status" -eq 0 ]
}

@test "errors when config.json is missing" {
  require_ruby
  run ruby "$MAKE_GEMFILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"config.json not found"* ]]
}

@test "errors on invalid JSON" {
  require_ruby
  echo 'not valid json' > config.json
  run ruby "$MAKE_GEMFILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"invalid JSON"* ]]
}
