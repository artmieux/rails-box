# Rails Box

Run any Rails command without installing Ruby or Rails locally — generators,
migrations, console, and more — via a container image.

## What it is

A thin toolkit that wraps a container image (Ruby + the Rails gem) so you can
bootstrap or drive a Rails project without a local Ruby toolchain. Bundler
still manages each project's own dependencies; the image only supplies the
environment to run `rails` commands.

## Structure

| Entry | Purpose |
|-------|---------|
| `rails-box` | Single entry point. By default runs a Rails command in a container with the current directory mounted at `/usr/src`; the `build` subcommand builds the image (from `config.json`, tagged `rails-box` + `rails-box-<ruby>-<rails>`, or `rails-box-<name>` with `--gemfile`). |
| `Dockerfile` | Builds from `ruby:<version>`; installs the minimal rails-only Gemfile, or (via the `app_gemfile` arg) a project's `Gemfile`. |
| `make_gemfile.rb` | Generates the `Gemfile` (`gem 'rails'`, optionally version-pinned), from `RAILS_VERSION` env or `config.json`. |
| `config.json` | Version pins: `RUBY_IMAGE_VERSION` (base image) and `RAILS_VERSION` (Rails gem). Empty = `latest`. |
| `install.sh` | One-line installer (downloads the script + siblings, symlinks into `$PATH`). |
| `homebrew/rails-box.rb` | Homebrew formula (for publishing via a tap). |
| `.github/workflows/ci.yml` | CI: runs the bats suite on push/PR. |
| `README.md` | User-facing docs. |
| `test/` | Bats test suite (mocks the engine + `jq`). |
| `LICENSE` | MIT. |

## How it works

`rails-box` is a single script that dispatches on its first argument: a
`build` argument selects build mode, otherwise it runs a Rails command.

Build mode reads `RUBY_IMAGE_VERSION` (base image) and `RAILS_VERSION` (Rails
gem) from `config.json`, then builds with those as a build arg and image tag.
Inside the build, `make_gemfile.rb` writes a `Gemfile` and Bundler installs
Rails (with `no_document`). Run mode verifies the image exists and runs
`rails <args>` with `$(pwd)` mounted at `/usr/src` (the image `WORKDIR`).

With `--gemfile`, build mode instead copies the project's `Gemfile`
(+ `Gemfile.lock`) into a temp build context and the Dockerfile installs those
gems (the `app_gemfile` build arg), tagging the result `rails-box-<name>`. That
"complete" image can run the project's `generate`/`db:migrate`/`console`.

The script resolves its own location (following symlinks) so `make_gemfile.rb`
and the `Dockerfile` are found regardless of cwd; `config.json` is looked up in
the cwd first (see Configuration).

### Container engine selection

The script auto-detects the container engine:

1. `CONTAINER_ENGINE` env var, if set (validated to exist).
2. `podman`, if installed.
3. `docker`, otherwise.

If neither is found, it errors with an install hint.

## Configuration

```json
{
  "RUBY_IMAGE_VERSION": "",
  "RAILS_VERSION":      ""
}
```

- `RUBY_IMAGE_VERSION` — base `ruby:x.y.z` image to pull.
- `RAILS_VERSION` — Rails gem version installed in the image.
- Empty = `latest`.

The script reads `config.json` from the current directory, falling back to the
one in the repository. `--config PATH` selects another file, and
`--ruby_version` / `--rails_version` override individual values.

## Common commands

```sh
rails-box build                                  # thin image (bootstrap)
rails-box build -p linux/amd64                   # target platform
rails-box new myapp --skip-bundle                # create a project
# drive a project with a complete image:
rails-box build --gemfile myapp/Gemfile --name myapp
rails-box -t myapp generate scaffold Post title:string
rails-box -t myapp db:migrate
```

## Testing

```sh
bats test/
```

Bats tests in `test/` mock the container engine and `jq` (fakes in
`test/bin/`), so they run without Docker or Podman installed.

## Notes / gotchas

- `--skip-bundle` on `new` is recommended to avoid native-gem compilation
  issues; run `bundle install` locally afterward.
- On SELinux systems (Fedora/RHEL) with rootless podman, the `$(pwd)` bind
  mount may need a relabel suffix (e.g. `:Z`) — not required on macOS.
- The `rails-box` script is meant to be symlinked into `$PATH`. It resolves
  `make_gemfile.rb` and the `Dockerfile` from its own directory (not the cwd),
  so those files must stay alongside it. (`config.json` is looked up in the cwd
  first, falling back to the script's directory.)
