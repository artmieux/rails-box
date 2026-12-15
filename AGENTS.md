# AGENTS.md

Instructions for AI agents working in this repository.

## Read first

The main project file is [`rails-box.md`](rails-box.md). Read it before
making changes — it is the single source of truth for what this project is, how
it works, and its conventions.

## Key facts

- **Language:** Bash (one entry script) + a small Ruby helper (`make_gemfile.rb`).
- **Purpose:** run any Rails command via a container image, without a local
  Ruby/Rails install.
- **Container engines:** works with both `podman` and `docker` (podman
  preferred when both are present), selected by the single `resolve_engine`
  function.
- **Entry points:**
  - `rails-box` — single script. Runs a Rails command by default, or builds the
    image via the `build` subcommand. `--gemfile PATH` bakes a project's gems
    into a `rails-box-<name>` image. Resolves `make_gemfile.rb`/`Dockerfile`
    from its own directory (following symlinks); `config.json` is looked up in
    the cwd first, then the script's directory.
  - `make_gemfile.rb` — generates the `Gemfile` from `RAILS_VERSION` env or
    `config.json` (runs inside the image).
- **Config:** `config.json` pins `RUBY_IMAGE_VERSION` (base image) and
  `RAILS_VERSION` (Rails gem). Read from cwd first, then the repo; overridable
  via `--config`, `--ruby_version`, `--rails_version`. Empty values default to
  `latest`.
- **Tests:** Bats suite in `test/` (`bats test/`). It mocks the container
  engine and `jq` via fakes in `test/bin/`, so no Docker/Podman is needed. CI
  runs it via `.github/workflows/ci.yml`.
- **Distribution:** `install.sh` and `homebrew/rails-box.rb` enumerate the
  script's sibling files (`rails-box`, `config.json`, `make_gemfile.rb`,
  `Dockerfile`) — if you add or rename a sibling, update both.

## Conventions

- Match the existing bash style: `set -euo pipefail`, `getopts` for flags,
  `&> /dev/null` redirects, `>&2` for errors, `exit 1` on failure.
- Errors go to stderr and mention a concrete fix (e.g. "Install it via
  `brew install jq`").
- `README.md` is user-facing documentation — keep it in sync with any
  behavior change.
- `rails-box` is a single executable (may be symlinked to `$PATH`); it must not
  rely on sourcing a sibling file for core logic.
