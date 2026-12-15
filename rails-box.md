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
| `build-image` | Reads `config.json`, builds the image, tags it `rails-box` (latest) and `rails-box-<ruby>-<rails>` (versioned). |
| `rails-box` | Runs a Rails command in a container with the current directory mounted at `/usr/src`. |
| `Dockerfile` | Builds from `ruby:<version>`, copies `config.json` + `make_gemfile.rb`, generates a `Gemfile`, runs `bundle install`. |
| `make_gemfile.rb` | Generates the `Gemfile` (source, optional `ruby` constraint, `gem 'rails'` with optional version) from `config.json`. |
| `config.json` | Version pins: `RUBY_IMAGE_VERSION`, `RUBY_VERSION`, `RAILS_VERSION`. Empty = `latest`. |
| `README.md` | User-facing docs. |
| `test/` | Bats test suite (mocks the engine + `jq`). |
| `LICENSE` | MIT. |

## How it works

1. `build-image` reads `RUBY_IMAGE_VERSION` (base image) and `RAILS_VERSION`
   (Rails gem), then builds with those as a build arg and image tag.
2. Inside the build, `make_gemfile.rb` writes a `Gemfile` and Bundler installs
   Rails (with `no_document`).
3. `rails-box` verifies the image exists and runs
   `rails <args>` with `$(pwd)` mounted at `/usr/src` (the image `WORKDIR`).

### Container engine selection

Both scripts auto-detect the container engine:

1. `CONTAINER_ENGINE` env var, if set (validated to exist).
2. `podman`, if installed.
3. `docker`, otherwise.

If neither is found, the script errors with an install hint. The same
detection block lives in both scripts — keep them in sync.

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
./build-image                      # build latest + versioned image
./build-image -p linux/amd64       # target platform (e.g. Apple Silicon)
rails-box new myapp --skip-bundle
rails-box -t 3.0.0-7.0.0 new myapp
rails-box db:migrate
rails-box console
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
