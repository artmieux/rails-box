# Rails Box

Run any Rails command without installing Ruby or Rails locally — generators, migrations, console, and more.

```sh
# Bootstrap a new Rails project (most common)
rails-box new myapp --skip-bundle

# Generate a scaffold
rails-box generate scaffold Post title:string body:text

# Run migrations
rails-box db:migrate

# Open a Rails console
rails-box console
```

Use a single container image — no need to install Ruby, rbenv, or match gem versions on your machine.

## Motivation

Bundler already manages a Rails project's dependencies — every generated project ships with its own `Gemfile` and `Gemfile.lock`. You don't need Rails installed globally; you just need a Ruby environment to run `rails new` once.

Rails Box provides exactly that: a thin container image with Ruby and the Rails gem. Use it to bootstrap the project, then `cd` into it and let Bundler take over. The gems in the image are only used to generate the project — after that, your local Bundler installs whatever the project's `Gemfile` specifies.

## Prerequisites

- A container engine — either [Podman](https://podman.io/) or
  [Docker Desktop](https://docs.docker.com/desktop/). Both work; the scripts
  prefer Podman when both are installed.
- [jq](https://jqlang.github.io/jq/) — a lightweight JSON processor (install via `brew install jq` on macOS)

### Choosing the container engine

The scripts auto-detect the engine in this order:

1. the `CONTAINER_ENGINE` environment variable, if set (`podman` or `docker`);
2. `podman`, if installed;
3. `docker`, otherwise.

To force a specific engine, prefix the command:

```sh
CONTAINER_ENGINE=docker ./build-image
CONTAINER_ENGINE=docker rails-box new myapp --skip-bundle
```

## Getting Started

Clone this repository to your local machine:

```sh
git clone git@github.com:artmieux/rails-box.git
cd rails-box
```

Ensure the script is executable (`build-image` is a symlink to `rails-box`, so
it needs no separate `chmod`):

```sh
chmod +x rails-box
```

## Specifying versions

Edit `config.json` to pin versions. Empty values default to `latest`.

```json
{
  "RUBY_IMAGE_VERSION":   "3.0.0",
  "RUBY_VERSION":         "3.0.0",
  "RAILS_VERSION":        "7.0.0"
}
```

- **`RUBY_IMAGE_VERSION`** — which `ruby:x.y.z` base image the container engine pulls.
- **`RUBY_VERSION`** — writes `ruby 'x.y.z'` into the Gemfile so Bundler enforces it at runtime.
- **`RAILS_VERSION`** — the Rails gem version installed in the image.

`RUBY_IMAGE_VERSION` and `RUBY_VERSION` are independently configurable but must be compatible when both are set. You can pin one without the other. If `RUBY_VERSION` is specified, it must not exceed `RUBY_IMAGE_VERSION` (or Bundler will refuse to install). A typical pattern: leave `RUBY_IMAGE_VERSION` empty (pulls `latest`) and set `RUBY_VERSION` to pin the Gemfile constraint.

## Building the image

```sh
rails-box build [-p PLATFORM] [-g GEMFILE] [-n NAME]
```

`build-image` is a symlink to `rails-box`, so `build-image …` is shorthand for
`rails-box build …`. Both build a Ruby image with Rails installed, tagged as
`rails-box` (convenience alias for the latest build) and
`rails-box-<ruby_v>-<rails_v>` (versioned, so multiple configurations can
coexist).

Use `-p` to set the target platform (e.g. `linux/amd64` for Apple Silicon Macs to avoid native gem compilation issues). Pass `-h` to see usage details.

### Complete image (run a project's full command set)

The image above is deliberately thin — it contains only Rails, so it can
bootstrap a project (`rails new`) but not run a project's own commands, which
need the gems from that project's `Gemfile` (`propshaft`, `sqlite3`, `puma`, …).

To build a project-specific image that can run `generate`, `db:migrate`,
`console`, and the rest, point `--gemfile` at the project's `Gemfile`:

```sh
rails-box build --gemfile path/to/myapp/Gemfile --name myapp
```

This installs the project's gems and tags the image `rails-box-myapp`.
`--name` defaults to the `Gemfile`'s parent directory, so it can be omitted
when that's already the name you want. Then drive the project with `-t`:

```sh
cd myapp
rails-box -t myapp generate scaffold Post title:string body:text
rails-box -t myapp db:migrate
```

## Installing

Symlink `rails-box` (and optionally `build-image`) into a directory on your
`$PATH` so either name can be used from any directory:

```sh
sudo ln -s "$PWD/rails-box" /usr/local/bin/rails-box
sudo ln -s "$PWD/rails-box" /usr/local/bin/build-image
```

The scripts resolve their own location, so `config.json`, `make_gemfile.rb`,
and the `Dockerfile` are found regardless of where you run them from. This only
needs to be repeated if the script itself is updated.

## Creating a new Rails app

```sh
rails-box [-t ruby_v-rails_v] [-h] new myproject --skip-bundle
cd myproject
bundle install
```

Use `-t` to select a specific versioned image (matching the tag suffix from `rails-box build`). The `rails-box-` prefix is added automatically.

> The `--skip-bundle` option is recommended to avoid compilation issues when compiling from a container on certain platforms. Running `bundle install` locally on the project folder avoids these issues.

## Running other Rails commands

Any Rails command can be invoked, not just `new`:

```sh
rails-box [-t ruby_v-rails_v] rails_command [rails_command_parameters]
```

This runs the command inside the latest image (or the versioned image if `-t` is used), passing all arguments through to `rails`.

> Commands that act on an existing project (`generate`, `db:migrate`, `console`,
> …) need the project's gems, which the thin image doesn't include. Build a
> complete image with `build-image --gemfile` (above) and select it with
> `rails-box -t <name>` for those.

Pass `-h` to see usage details.

## Testing

Tests use [Bats](https://github.com/bats-core/bats-core) (install via
`brew install bats-core` on macOS). They mock the container engine and `jq`,
so no Docker/Podman installation is required:

```sh
bats test/
```

The suite covers `build-image`, `rails-box`, and `make_gemfile.rb` —
engine selection, config mapping, flag handling, and error paths.
