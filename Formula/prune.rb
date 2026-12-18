# Homebrew formula for the prune CLI, the terminal companion to Prune.app.
class Prune < Formula
  desc "Find and clean reclaimable disk space on macOS from the terminal"
  homepage "https://prune.gh0styx.com"
  url "https://github.com/gh0styx/prune/archive/refs/tags/cli-v0.1.15.tar.gz"
  sha256 "35cee4693ceab738851b797395338cee920e0f632ae219ce4a4226428581f20b"
  license "MIT"

  depends_on xcode: ["16.0", :build]
  depends_on macos: :ventura

  def install
    cd "cli" do
      # Xcode's default build backend can invoke dsymutil, which Homebrew's build sandbox may refuse.
      system "swift", "build", "--disable-sandbox", "--build-system", "native",
             "--configuration", "release", "-Xswiftc", "-gnone"
      products = Utils.safe_popen_read("swift", "build", "--show-bin-path", "--build-system", "native", "--configuration", "release").strip
      bin.install Pathname(products)/"prune"
    end
  end

  test do
    require "json"
    assert_equal "prune #{version}", shell_output("#{bin}/prune --version").strip
    capabilities = JSON.parse(shell_output("#{bin}/prune capabilities --json"))
    assert_equal 1, capabilities.fetch("raycastAPI")
    assert_equal version.to_s, capabilities.fetch("version")

    # Analyze generated data without moving or deleting anything.
    fixture = testpath/"prune-fixture.txt"
    fixture.write("Prune Homebrew smoke test." * 1024)
    analysis = JSON.parse(shell_output("#{bin}/prune analyze --path #{testpath.to_s.shellescape} --json"))
    entry = analysis.fetch("entries").find { |item| File.realpath(item.fetch("path")) == File.realpath(fixture) }
    assert_operator entry.fetch("bytes"), :>, 0
    assert_path_exists fixture
  end
end
