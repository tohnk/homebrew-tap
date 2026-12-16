require "etc"

class LlmProxy < Formula
  desc "SSE-resumable LLM API proxy"
  homepage "https://github.com/tohnk/llm-proxy"
  url "https://github.com/tohnk/llm-proxy/archive/refs/tags/v0.1.4.tar.gz"
  sha256 "0a998f991d53c3ad6b497a2fd8d52fa79bec58feea51db90ae6e21606720a478"
  license "MIT" # match whatever license llm-proxy actually uses

  # Intentionally use the user's existing rustup installation.
  # No depends_on "rust" => :build

  def install
    # Get the account's real home, not Homebrew's temporary HOME.
    real_home = Etc.getpwuid(Process.uid).dir
    cargo_bin = "#{real_home}/.cargo/bin"
    cargo = "#{cargo_bin}/cargo"
    rustc = "#{cargo_bin}/rustc"

    [cargo, rustc].each do |tool|
      odie "Expected rustup tool at #{tool}, but it is missing or not executable." unless File.executable?(tool)
    end

    # Tell rustup where the already-installed toolchains live.
    ENV["RUSTUP_HOME"] = "#{real_home}/.rustup"

    # Keep Cargo's downloads, cache and lock files inside the sandbox.
    ENV["CARGO_HOME"] = (buildpath/"cargo-home").to_s

    # Make Rust tools available to Cargo and dependency build scripts.
    ENV.prepend_path "PATH", cargo_bin

    # Explicitly select rustup's compiler as well as its Cargo.
    ENV["RUSTC"] = rustc

    # Show actual errors rather than hiding them behind "Cargo not found".
    system cargo, "--version"
    system rustc, "--version"

    # Install into Homebrew's prefix using the existing Rust toolchain.
    system cargo, "install", *std_cargo_args
  end

  test do
    assert_match "llm-proxy", shell_output("#{bin}/llm-proxy --help")
  end
end
