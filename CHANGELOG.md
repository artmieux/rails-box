# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.1] - 2026-12-15

### Changed

- Default `config.json` is now empty, so Ruby and Rails resolve to `latest` — a
  better default for bootstrapping. Pin versions via `config.json` or the
  `--ruby_version` / `--rails_version` / `--config` flags.

## [0.1.0] - 2026-12-15

First public release.

### Added

- `rails-box` — run any Rails command in a container with the current directory mounted at `/usr/src`.
- `rails-box build` — build the image; `--gemfile` bakes a project's gems into a per-project "complete" image.
- Podman and Docker auto-detection, with a `CONTAINER_ENGINE` override.
- Version pinning via `config.json` (looked up in the cwd, then the repo) and `--config` / `--ruby_version` / `--rails_version` flags.
- One-line installer (`install.sh`), a Homebrew formula, and a CI workflow (Bats suite).

### Changed

- Renamed the project from `rails-docker` to `rails-box`.

### Removed

- The standalone `build-image` script — `rails-box build` is the single build interface.
- The redundant `RUBY_VERSION` config key (the base image version is `RUBY_IMAGE_VERSION`).

[0.1.1]: https://github.com/artmieux/rails-box/releases/tag/v0.1.1
[0.1.0]: https://github.com/artmieux/rails-box/releases/tag/v0.1.0
