require "etc"

class KeyboardSwitcher < Formula
  desc "Auto-disable laptop keyboard and trackpad when external input connects"
  homepage "https://github.com/tohnk/keyboard-switcher"
  url "https://github.com/tohnk/keyboard-switcher/archive/refs/tags/v0.3.0.tar.gz"
  sha256 "45bd8262c21b7fefac7a326fac3778edd706f2277b3f3786acc22cae94be2aaa"
  license "MIT"

  depends_on :linux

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
    pkgshare.install "config.example.toml", "systemd/keyboard-switcher.service"
  end

  service do
    run [opt_bin/"keyboard-switcher", "run", "--config", "/etc/keyboard-switcher/config.toml"]
    keep_alive true
    require_root true
  end

  def caveats
    <<~EOS
      Run one-command setup (auto-configures verified profiles like Fedora Kinoite,
      and refuses to mutate unverified distros):
        sudo #{opt_bin}/keyboard-switcher setup

      Preview planned changes without modifying your system:
        sudo #{opt_bin}/keyboard-switcher setup --dry-run

      Cleanly revert everything setup installed (including any SELinux relabels):
        sudo keyboard-switcher uninstall
    EOS
  end

  test do
    assert_match "keyboard-switcher #{version}", shell_output("#{bin}/keyboard-switcher --version")
    assert_match "Automatically disable built-in laptop keyboard", shell_output("#{bin}/keyboard-switcher --help")
  end
end
