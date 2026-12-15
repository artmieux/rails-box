# Rails Box

[![CI](https://github.com/artmieux/rails-box/actions/workflows/ci.yml/badge.svg)](https://github.com/artmieux/rails-box/actions/workflows/ci.yml)

Run any Rails command without installing Ruby or Rails locally — generators, migrations, console, and more.

## Quick start

Install it:

```sh
curl -fsSL https://raw.githubusercontent.com/artmieux/rails-box/main/install.sh | sh
# or: brew tap artmieux/rails-box && brew install rails-box
```

Bootstrapping is normally a chicken-and-egg: `rails new` is itself a Rails
command, so you'd install Ruby *and* Rails before creating a project. The image
already ships both, so you skip that:

```sh
rails-box new myapp --skip-bundle            # 1. create the project
rails-box build --gemfile myapp/Gemfile      # 2. one image with the app's gems
cd myapp
rails-box -t myapp generate scaffold Post title:string body:text
rails-box -t myapp db:migrate                # 3. migrations, console, etc. just work
rails-box -t myapp console
```

Pin the Ruby and Rails versions:

```sh
rails-box build --ruby_version 3.4.0 --rails_version 8.0.0
rails-box -t 3.4.0-8.0.0 new otherapp --skip-bundle
```

Use a container image — no need to install Ruby, rbenv, or match gem versions on your machine.

## Motivation

Bundler already manages a Rails project's dependencies — every generated project ships with its own `Gemfile` and `Gemfile.lock`. You don't need Rails installed globally; you just need a Ruby environment to run `rails new` once.

Rails Box provides exactly that: a thin container image with Ruby and the Rails gem. Use it to bootstrap the project, then `cd` into it and let Bundler take over. The gems in the image are only used to generate the project — after that, your local Bundler installs whatever the project's `Gemfile` specifies.

## Why not just …?

rails-box isn't a replacement for a full local Ruby environment — a daily Rails
developer may still want rbenv/mise for editor and debugger integration. It's
for the rest of the time: you want to run a Rails command *now* without
installing or maintaining a Ruby toolchain.

| Instead of | rails-box |
|------------|-----------|
| [rbenv](https://github.com/rbenv/rbenv) / [mise](https://mise.jdx.dev) / [asdf](https://asdf-vm.com) — install & switch Ruby versions | No local Ruby at all; the image carries it |
| [Docker Compose](https://docs.docker.com/compose/) + a custom `Dockerfile` | Zero config for the common case; one shared image |
| [Devcontainers](https://containers.dev) — a full containerized editor environment | Lighter: just run commands, no editor plumbing |
| `docker run -it ruby:3 rails …` typed by hand | Version pinning, image tags, mount handling, engine autodetect — one command |
| `brew install ruby` (system Ruby) | Isolated, no PATH or version conflicts |

Two things set it apart:

- **Podman *or* Docker** — rootless Podman works out of the box, no Docker
  Desktop license or daemon.
- **Per-project "complete" images** — `rails-box build --gemfile` bakes a
  project's gems so `generate`/`db:migrate`/`console` work without touching
  your machine.

## Prerequisites

- A container engine — either [Podman](https://podman.io/) or
  [Docker Desktop](https://docs.docker.com/desktop/). Both work; the script
  prefers Podman when both are installed.
- [jq](https://jqlang.github.io/jq/) — a lightweight JSON processor (needed to
  build an image; install via `brew install jq` on macOS)

On macOS, Podman runs in a VM: `brew install podman`, then
`podman machine init && podman machine start` before first use. Docker Desktop
is a GUI app whose CLI is on `$PATH` by default.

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
directory first, falling back to the one in the repository. Empty values
default to `latest`.

```json
{
  "RUBY_IMAGE_VERSION":   "4.0.10",
  "RAILS_VERSION":        "8.1.4.1"
}
```

- **`RUBY_IMAGE_VERSION`** — which `ruby:x.y.z` base image the container engine pulls.
- **`RAILS_VERSION`** — the Rails gem version installed in the image.

Override without editing the file:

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

> The `--skip-bundle` option is recommended to avoid compilation issues when compiling from a container on certain platforms. Running `bundle install` locally on the project folder avoids these issues.

## Running other Rails commands

Any Rails command can be invoked, not just `new`:

```sh
rails-box [-t TAG] rails_command [rails_command_parameters]
```

This runs the command inside the latest image (or the tagged image selected by `-t`), passing all arguments through to `rails`.

> Commands that act on an existing project (`generate`, `db:migrate`, `console`,
> …) need the project's gems, which the thin image doesn't include. Build a
> complete image with `rails-box build --gemfile` (above) and select it with
> `rails-box -t <name>` for those.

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

The suite covers `rails-box` (run + build modes) and `make_gemfile.rb` —
engine selection, config mapping, flag handling, and error paths.
