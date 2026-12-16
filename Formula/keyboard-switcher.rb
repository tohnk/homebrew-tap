require "etc"

class KeyboardSwitcher < Formula
  desc "Auto-disable laptop keyboard and trackpad when external input connects"
  homepage "https://github.com/tohnk/keyboard-switcher"
  url "https://github.com/tohnk/keyboard-switcher/archive/refs/tags/v0.1.2.tar.gz"
  sha256 "5edba19befb619115ed66022273795bbbacfaef85df3a56e1c55d90722e477d1"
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
      Generate a hardware-pinned config for your laptop first:
        sudo #{opt_bin}/keyboard-switcher init --output /etc/keyboard-switcher/config.toml

      Conventional sudo systemd install (recommended on Fedora Kinoite / SELinux):
        sudo install -Dm755 #{opt_bin}/keyboard-switcher /usr/local/bin/keyboard-switcher
        sudo restorecon -v /usr/local/bin/keyboard-switcher
        sudo install -Dm644 #{pkgshare}/keyboard-switcher.service /etc/systemd/system/keyboard-switcher.service
        sudo systemctl daemon-reload
        sudo systemctl enable --now keyboard-switcher.service

      Or use Homebrew's systemd service manager directly:
        sudo "$(which brew)" services start keyboard-switcher
      (Note: on stock Fedora Kinoite, SELinux may block systemd from executing
      binaries under /home/linuxbrew unless labeled bin_t; use the /usr/local/bin
      steps above if `systemctl status homebrew.keyboard-switcher` shows 203/EXEC.)
    EOS
  end

  test do
    assert_match "keyboard-switcher #{version}", shell_output("#{bin}/keyboard-switcher --version")
    assert_match "Automatically disable built-in laptop keyboard", shell_output("#{bin}/keyboard-switcher --help")
  end
end
