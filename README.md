# Rails Box

[![CI](https://github.com/artmieux/rails-box/actions/workflows/ci.yml/badge.svg)](https://github.com/artmieux/rails-box/actions/workflows/ci.yml)

Run any Rails command without installing Ruby or Rails locally — generators, migrations, console, and more.

## Installation

Install the latest release with the one-line installer:

```sh
curl -fsSL https://raw.githubusercontent.com/artmieux/rails-box/main/install.sh | sh
```

Or via Homebrew:

```sh
brew tap artmieux/rails-box
brew trust artmieux/rails-box
brew install rails-box
```

See [Prerequisites](#prerequisites) below before installing.

## Quick start

Bootstrapping a Rails app is often a chicken-and-egg problem: `rails new` needs Ruby and Rails installed, but many people prefer to manage Ruby versions with other tools. A per-project `.ruby-version` and `Gemfile` add a further requirement — a local Ruby and Bundler.

`rails-box` automates building and using an image with Ruby and Rails, so you
can skip all that:

```sh
rails-box new myapp --skip-bundle            # latest Ruby and Rails

# or pin the versions first, then bootstrap
rails-box build --ruby_version 3.4.0 --rails_version 8.0.0
rails-box -t 3.4.0-8.0.0 new myapp --skip-bundle
```

## Motivation

Bundler already manages a Rails project's dependencies — every generated project ships with its own `Gemfile` and `Gemfile.lock`. You don't need Rails installed globally; you just need a Ruby environment to run `rails new` once.

Rails Box provides exactly that: a thin container image with Ruby and the Rails gem. Use it to bootstrap the project, then `cd` into it and let Bundler take over. The gems in the image are only used to generate the project — after that, your local Bundler installs whatever the project's `Gemfile` specifies.

## Why not just …?

`rails-box` isn't a replacement for a full local Ruby environment — a daily Rails
developer may still want rbenv/mise for editor and debugger integration. It's
for the times when you want to run a Rails command *now* without
installing or maintaining a Ruby toolchain.

| Instead of | rails-box |
|------------|-----------|
| [rbenv](https://github.com/rbenv/rbenv) / [mise](https://mise.jdx.dev) / [asdf](https://asdf-vm.com) — install and switch Ruby versions | No local Ruby at all; the image carries it |
| [Docker Compose](https://docs.docker.com/compose/) and a custom `Dockerfile` | Zero config for the common case; one shared image |
| [Devcontainers](https://containers.dev) — a full containerized editor environment | Lighter: just run commands, no editor plumbing |
| `docker run -it ruby:3 rails …` typed by hand | Version pinning, image tags, mount handling, engine autodetect — one command |
| `brew install ruby` (system Ruby) | Isolated, no PATH or version conflicts |

Two things set it apart:

- **Podman *or* Docker** — rootless Podman works out of the box, with no Docker
  Desktop license or daemon required.
- **Optional "complete" images** — if you want more than bootstrapping,
  `rails-box build --gemfile` bakes a project's gems into its own image so
  `generate`/`db:migrate`/`console` work too.

## Prerequisites

- A container engine — either [Podman](https://podman.io/) or
  [Docker Desktop](https://docs.docker.com/desktop/). Both work; the script
  prefers Podman when both are installed.
- [jq](https://jqlang.github.io/jq/) — a lightweight JSON processor (needed to
  build an image; install via `brew install jq` on macOS).

### Choosing the container engine

The script auto-detects the engine in this order:

1. the `CONTAINER_ENGINE` environment variable, if set (`podman` or `docker`);
2. `podman`, if installed;
3. `docker`, otherwise.

To force a specific engine, prefix the command:

```sh
CONTAINER_ENGINE=docker rails-box build
CONTAINER_ENGINE=docker rails-box new myapp --skip-bundle
```

## Specifying versions

Versions are read from `config.json`, which the script looks for in the current
directory first, falling back to the one in the repository. Empty values default
to `latest` — a fresh checkout just uses the newest Ruby and Rails:

```json
{
  "RUBY_IMAGE_VERSION":   "",
  "RAILS_VERSION":        ""
}
```

- **`RUBY_IMAGE_VERSION`** — the `ruby:x.y.z` base image the container engine pulls.
- **`RAILS_VERSION`** — the Rails gem version installed in the image.

To pin versions, fill in those values, or override on the command line:

```sh
rails-box build --ruby_version 3.4.0 --rails_version 8.0.0   # per-value override
rails-box build --config path/to/config.json                 # use another file
```

## Building the image

```sh
rails-box build [-p PLATFORM] [-g GEMFILE] [-n NAME] [--config PATH] [--ruby_version V] [--rails_version V]
```

This builds a Ruby image with Rails installed, tagged as `rails-box`
(convenience alias for the latest build) and `rails-box-<ruby_v>-<rails_v>`
(versioned, so multiple configurations can coexist).

Use `-p` to set the target platform. On Apple Silicon Macs, `linux/amd64` runs the container under emulation, which some packages (or specific Ruby/Rails versions) need to avoid native-gem compilation issues. Pass `-h` to see usage details.

### Optional: per-project "complete" image

The thin image can bootstrap a project (`rails new`) but not run a project's
own commands, which need the gems from that project's `Gemfile` (`propshaft`,
`sqlite3`, `puma`, …).

If you also want `generate`/`db:migrate`/`console`, build a per-project image:

```sh
rails-box build --gemfile myapp/Gemfile      # 1. one image with the app's gems
cd myapp
rails-box -t myapp generate scaffold Post title:string body:text
rails-box -t myapp db:migrate                # 2. everything just works
rails-box -t myapp console
```

`--name` overrides the tag name; it defaults to the `Gemfile`'s parent
directory.

## Creating a new Rails app

```sh
rails-box new myproject --skip-bundle
cd myproject
bundle install
```

To bootstrap with specific versions, build a pinned image and select it with `-t`:

```sh
rails-box build --ruby_version 3.4.0 --rails_version 8.0.0
rails-box -t 3.4.0-8.0.0 new myproject --skip-bundle
```

Use `-t` to select a specific tagged image (a versioned build or a complete image); the `rails-box-` prefix is added automatically.

> The `--skip-bundle` option is recommended to avoid compilation issues on certain platforms; run `bundle install` locally on the project instead.

## Running other Rails commands

Any Rails command can be invoked, not just `new`:

```sh
rails-box [-t TAG] rails_command [rails_command_parameters]
```

This runs the command inside the latest image (or the tagged image selected by `-t`), passing all arguments through to `rails`.

> Commands that act on an existing project (`generate`, `db:migrate`, `console`,
> …) need the project's gems, which the thin image doesn't include. Build a
> complete image with `rails-box build --gemfile` (above) and select it with
> `rails-box -t <name>` to run them.

Pass `-h` to see usage details.

## Development

To run from a checkout instead of the installer:

```sh
git clone git@github.com:artmieux/rails-box.git ~/rails-box
cd ~/rails-box
chmod +x rails-box
ln -s "$PWD/rails-box" ~/.local/bin/rails-box
```

## Testing

Tests use [Bats](https://github.com/bats-core/bats-core) (install via
`brew install bats-core` on macOS). They mock the container engine and `jq`,
so no Docker/Podman installation is required:

```sh
bats test/
```

The suite covers `rails-box` (run and build modes) and `make_gemfile.rb` —
engine selection, config mapping, flag handling, and error paths.
