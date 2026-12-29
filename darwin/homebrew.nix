{
  config,
  pkgs,
  lib,
  system,
  ...
}: {
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true;
      cleanup = "zap"; # Remove everything not listed
    };

    global.brewfile = true;
    # Core homebrew packages
    brews =
      [
        "agent-browser"
        "displayplacer"
        # Brew rather than nix: nixpkgs' fnox 1.51.0 build.rs needs Node 26 on PATH (macOS Touch ID UI).
        "fnox"
        "helm"
        # Brew rather than nix: nixpkgs' zig 0.16.0 (herdr build dep) fails to compile on darwin.
        "herdr"
        "hunk"
        "lazygit"
        # Brew rather than nix: nixpkgs' mole-cleaner lags the upstream releases.
        "mole"
        # node is wanted in its own right: global npm CLIs live under
        # /opt/homebrew/lib, and the /usr/local/bin symlinks in system.nix need
        # node + npx to exist. Listed explicitly so it stops riding along as a
        # transitive dep of agent-browser/bitwarden-cli, where `cleanup = "zap"`
        # would take it out the moment either of those goes away.
        "node"
        "ollama"
        "ripgrep"
        "shaharia-lab/tap/slackcli"
        "uv"
      ]
      ++ lib.optionals (system == "aarch64-darwin") [
        "bitwarden-cli"
      ];

    # Default casks for all machines
    casks =
      [
        "android-platform-tools"
        "bettershot"
        "dockdoor"
        "xykong/tap/flux-markdown"
        "font-monaspace"
        "font-zed-mono-nerd-font"
        "karabiner-elements"
        "mitmproxy"
        "raycast"
        "swiftbar"
        "claude"
        "codexbar"
        "yaak"
      ]
      ++ lib.optionals (system == "aarch64-darwin") [
        "ghostty"
        # Trust Hex only: validating the whole tap fails on its Thermite formula.
        {
          name = "anomalyco/tap/hex";
          trusted = true;
        }
      ];

    # Vendor taps only for packages homebrew-core does not carry. A tap-qualified
    # pin freezes silently the moment the tap stops bumping its formula — brew
    # reports no error, since as far as it knows there is no newer version.
    # `just brew-audit` is what notices.
    taps = [
      "anomalyco/tap"
      {
        name = "xykong/tap";
        trusted = true;
      }
      {
        name = "shaharia-lab/tap";
        trusted = true;
      }
    ];
  };
}
