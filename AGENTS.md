# AGENTS.md

Instructions for AI agents working in this repository.

## Read first

The main project file is [`rails-box.md`](rails-box.md). Read it before
making changes — it is the single source of truth for what this project is, how
it works, and its conventions.

## Key facts

- **Language:** Bash (two entry scripts) + a small Ruby helper (`make_gemfile.rb`).
- **Purpose:** run any Rails command via a single container image, without a
  local Ruby/Rails install.
- **Container engines:** scripts must work with both `podman` and `docker`
  (podman preferred when both are present). The shared engine-detection block
  is duplicated in `build-image` and `rails-box` — keep them in sync.
- **Entry points:**
  - `build-image` — builds and tags the image; `--gemfile PATH` bakes a
    project's gems into a `rails-box-<name>` image.
  - `rails-box` — runs a Rails command in a container with `$(pwd)` mounted.
  - `make_gemfile.rb` — generates the `Gemfile` from `config.json` (runs inside
    the image).
- **Config:** `config.json` pins `RUBY_IMAGE_VERSION`, `RUBY_VERSION`,
  `RAILS_VERSION`. Empty values default to `latest`.
- **Tests:** Bats suite in `test/` (`bats test/`). It mocks the container
  engine and `jq` via fakes in `test/bin/`, so no Docker/Podman is needed.

## Conventions

- Match the existing bash style: `set -euo pipefail`, `getopts` for flags,
  `&> /dev/null` redirects, `>&2` for errors, `exit 1` on failure.
- Errors go to stderr and mention a concrete fix (e.g. "Install it via
  `brew install jq`").
- `README.md` is user-facing documentation — keep it in sync with any
  behavior change.
- Scripts are executable standalone files (may be copied to `$PATH`), so do not
  rely on sourcing a sibling file for core logic.
