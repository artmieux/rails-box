#!/bin/sh
# Install rails-box into a prefix directory and symlink it into a directory on
# your PATH.
#
# One-liner:
#   curl -fsSL https://raw.githubusercontent.com/artmieux/rails-box/main/install.sh | sh
# Or from a checkout:
#   ./install.sh
#
# Override the defaults with:
#   RAILS_BOX_PREFIX  install directory      (default: ~/.rails-box)
#   RAILS_BOX_BIN     symlink target dir     (default: ~/.local/bin)
set -eu

PREFIX="${RAILS_BOX_PREFIX:-$HOME/.rails-box}"
BIN_DIR="${RAILS_BOX_BIN:-$HOME/.local/bin}"
BASE="${RAILS_BOX_URL:-https://raw.githubusercontent.com/artmieux/rails-box/main}"

mkdir -p "$PREFIX" "$BIN_DIR"

for file in rails-box config.json make_gemfile.rb Dockerfile; do
  curl -fsSL "$BASE/$file" -o "$PREFIX/$file"
done

chmod +x "$PREFIX/rails-box"

ln -sf "$PREFIX/rails-box" "$BIN_DIR/rails-box"

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) echo "warning: $BIN_DIR is not on your PATH" >&2 ;;
esac

echo "Installed rails-box in $PREFIX (linked to $BIN_DIR/rails-box)."
echo "Run 'rails-box build' to build the image, then 'rails-box new myapp --skip-bundle'."
