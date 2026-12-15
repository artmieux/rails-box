# Rails Box

Run any Rails command without installing Ruby or Rails locally — generators,
migrations, console, and more — via a single container image.

## What it is

A thin toolkit that wraps a container image (Ruby + the Rails gem) so you can
bootstrap or drive a Rails project without a local Ruby toolchain. Bundler
still manages each project's own dependencies; the image only supplies the
environment to run `rails` commands.

## Structure

| Entry | Purpose |
|-------|---------|
| `rails-box` | Single entry point. By default runs a Rails command in a container with the current directory mounted at `/usr/src`; the `build` subcommand builds the image. |
| `build-image` | Symlink to `rails-box`; invokes build mode. Builds from `config.json`, tags `rails-box` (latest) and `rails-box-<ruby>-<rails>` (versioned), or `rails-box-<name>` with `--gemfile`. |
| `Dockerfile` | Builds from `ruby:<version>`; installs the minimal rails-only Gemfile, or (via the `app_gemfile` arg) a project's `Gemfile`. |
| `make_gemfile.rb` | Generates the `Gemfile` (source, optional `ruby` constraint, `gem 'rails'` with optional version) from `config.json`. |
| `config.json` | Version pins: `RUBY_IMAGE_VERSION`, `RUBY_VERSION`, `RAILS_VERSION`. Empty = `latest`. |
| `README.md` | User-facing docs. |
| `test/` | Bats test suite (mocks the engine + `jq`). |
| `LICENSE` | MIT. |

## How it works

`rails-box` is a single script that dispatches on how it's invoked: a
`build-image` symlink (or a `build` first argument) selects build mode,
otherwise it runs a Rails command.

Build mode reads `RUBY_IMAGE_VERSION` (base image) and `RAILS_VERSION` (Rails
gem) from `config.json`, then builds with those as a build arg and image tag.
Inside the build, `make_gemfile.rb` writes a `Gemfile` and Bundler installs
Rails (with `no_document`). Run mode verifies the image exists and runs
`rails <args>` with `$(pwd)` mounted at `/usr/src` (the image `WORKDIR`).

With `--gemfile`, build mode instead copies the project's `Gemfile`
(+ `Gemfile.lock`) into a temp build context and the Dockerfile installs those
gems (the `app_gemfile` build arg), tagging the result `rails-box-<name>`. That
"complete" image can run the project's `generate`/`db:migrate`/`console`.

The script resolves its own location (following symlinks) so `config.json`,
`make_gemfile.rb`, and the `Dockerfile` are found regardless of cwd.

### Container engine selection

The script auto-detects the container engine:

1. `CONTAINER_ENGINE` env var, if set (validated to exist).
2. `podman`, if installed.
3. `docker`, otherwise.

If neither is found, it errors with an install hint.

## Configuration

```json
{
  "RUBY_IMAGE_VERSION": "3.0.0",
  "RUBY_VERSION":       "3.0.0",
  "RAILS_VERSION":      "7.0.0"
}
```

- `RUBY_IMAGE_VERSION` — base `ruby:x.y.z` image to pull.
- `RUBY_VERSION` — writes `ruby 'x.y.z'` into the Gemfile.
- `RAILS_VERSION` — Rails gem version installed in the image.

`RUBY_IMAGE_VERSION` and `RUBY_VERSION` are independent but must be compatible
when both set; `RUBY_VERSION` must not exceed `RUBY_IMAGE_VERSION`.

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
- The `rails-box` script is meant to be copied to `$PATH`
  (`sudo cp rails-box /usr/local/bin`), so it must not depend on sibling
  files for core logic.
