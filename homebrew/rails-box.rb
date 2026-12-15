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
#   brew trust artmieux/rails-box   # Homebrew 7 requires trusting third-party taps
#   brew install rails-box
class RailsBox < Formula
  desc "Run Rails commands in a container without installing Ruby locally"
  homepage "https://github.com/artmieux/rails-box"
  license "MIT"

  url "https://github.com/artmieux/rails-box/archive/refs/tags/v0.1.1.tar.gz"
  sha256 "6cfb9819aace74f86f25234fde0555a099c60b3d24523331c91f12793fb78653"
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
