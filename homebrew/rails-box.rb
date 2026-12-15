# Homebrew formula for rails-box.
#
# Publish it in a tap so users can `brew install rails-box`:
#
#   mkdir -p homebrew-rails-box/Formula
#   cp homebrew/rails-box.rb homebrew-rails-box/Formula/rails-box.rb
#   cd homebrew-rails-box && git init
#   git add -A && git commit -m "Add rails-box formula"
#   git remote add origin git@github.com:artmieux/homebrew-rails-box.git
#   git push -u origin main
#
# Users then run:
#   brew tap artmieux/rails-box
#   brew install rails-box
class RailsBox < Formula
  desc "Run Rails commands in a container without installing Ruby locally"
  homepage "https://github.com/artmieux/rails-box"
  license "MIT"

  # Once a release is tagged, uncomment these and fill in the sha256
  # (`brew fetch` or `shasum -a 256` can compute it for you):
  # url "https://github.com/artmieux/rails-box/archive/refs/tags/v0.1.0.tar.gz"
  # sha256 "0000000000000000000000000000000000000000000000000000000000000000"
  head "https://github.com/artmieux/rails-box.git", branch: "main"

  depends_on "jq"

  def install
    libexec.install "rails-box", "config.json", "make_gemfile.rb", "Dockerfile"
    bin.install_symlink libexec/"rails-box"
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/rails-box -h")
  end
end
