# Workarounds

Temporary deviations from upstream applied to this config to work around bugs we don't control. Each entry stays here until upstream is fixed and the workaround can be removed.

## How to revisit

1. Pick an entry below.
2. Follow its **Retest** step (usually: undo the workaround and run `just c`).
3. If `just c` succeeds, upstream is fixed — remove the workaround and delete the entry.
4. If it still fails, restore the workaround and append today's date to **Last reproduced**.

---

## Open

### `fnox` built from brew — nixpkgs build fails on darwin (build.rs needs Node 26)

- **Opened**: 2026-12-28
- **Last reproduced**: 2026-12-28 (nixpkgs fnox 1.51.0)

`fnox-core`'s `build.rs` shells out to Node.js 26 to build the macOS Touch ID approval UI and panics when `node` isn't in the sandbox.

Workaround: dropped `fnox` from `hosts/{mbp,m4mini}/home.nix` and added it to `darwin/homebrew.nix` (bottled in homebrew-core).

**Retest**: move `fnox` back into `home.packages`, run `just c`. If the build succeeds, remove the brew entry and this section.

---

### `herdr` built from brew — nixpkgs zig 0.16.0 fails to compile on darwin

- **Opened**: 2026-12-28
- **Last reproduced**: 2026-12-28 (nixpkgs herdr 0.9.5 / zig 0.16.0)

`zig-0.16.0` fails in its bootstrap `zig2.c` with `incompatible pointer types passing 'uintptr_t *' to parameter of type 'uint64_t *'`, which takes `herdr` down with it.

Workaround: dropped `herdr` from `hosts/{mbp,m4mini}/home.nix` and added it to `darwin/homebrew.nix` (bottled in homebrew-core).

**Retest**: move `herdr` back into `home.packages`, run `just c`. If the build succeeds, remove the brew entry and this section.

---

### `teleport` built from brew — nixpkgs build fails on darwin (LTO bitcode in `librdp_client.a`)

- **Opened**: 2026-11-17
- **Last reproduced**: 2026-11-17 (nixpkgs teleport 18.10.0)

The nix build fails with `disallowed LTO section __LLVM,__bitcode in #cgo LDFLAGS: .../lib/librdp_client.a` (Go's cgo linker-flag check rejects the Rust RDP client static lib).

Workaround: dropped `teleport` from `hosts/mbp/home.nix` and added it to `hosts/mbp/homebrewoverrides.nix` (bottled in homebrew-core).

**Retest**: move `teleport` back into `home.packages`, run `just c`. If the build succeeds, remove the brew entry and this section.

---

### `herdr-annotate` staged by nix — `plugin link` skips `[[build]]` and `plugin_root` resolves to the store

- **Opened**: 2026-09-09
- **Last reproduced**: 2026-09-09, 2026-09-21 (herdr 0.9.0, herdr-annotate 0.5.0 / plannotator-tui 0.9.0), 2026-10-07 (herdr 0.9.3 — probe plugin linked via `plugin link`: build step did not run, and a symlinked manifest still resolved `plugin_root` to its realpath), 2026-11-03 (herdr 0.9.5 — same probe: no build step, `plugin_root` is the realpath)

`herdr-annotate` ships `[[build]]` steps that download two pinned release binaries into `<plugin root>/bin`: its own native runtime (`herdr-annotate.exe`, behind the terminal-annotation actions) and `plannotator-tui` (behind document review). Two things keep them from running here:

- `herdr plugin link` never runs build steps — only `herdr plugin install` does, and this config links every plugin from a home-manager-managed path so it converges on a fresh machine.
- herdr records `plugin_root` as the *realpath* of `herdr-plugin.toml`, so even the recursive symlink tree home-manager builds resolves to the read-only nix store path. A build step would have nowhere to write.

Workaround: `home/herdr/plugins/annotate.nix` copies the upstream source and stages both release binaries into `bin/` at build time, writing the same `bin/<name>.version` stamps that upstream's `scripts/fetch-*.sh` would, so the build steps are no-ops if herdr ever does run them. Versions and per-system hashes (from each release's `SHA256SUMS`) live in `home/herdr/plugins/annotate-pins.json`, and `dontStrip = true` because the binaries' ad-hoc macOS signatures are load-bearing — rewriting the Mach-O makes the kernel refuse to exec it. The derivation asserts upstream's own pins (`<name>.version`) against the versions it fetches, so a source bump that moves a pin fails the build instead of silently shipping an old binary. Until 2026-10-07 only `plannotator-tui` was staged, so the terminal-annotation actions pointed at a missing `herdr-annotate.exe`.

**Retest**: after a `nix flake update` that bumps `herdr-annotate` or a herdr release, check whether `herdr plugin link` has learned to run `[[build]]` steps and whether `plugin_root` can point at a writable directory. If both hold, `annotate.nix` can be dropped and the input linked directly like `vim-herdr-navigation`.

**Note**: bumping the input is not a no-op — if upstream moves a binary pin, the build fails by design. `scripts/update-herdr-annotate.sh` (`just update-herdr-annotate`, run by `just update` after every `nix flake update`) does the refresh: for each binary in the pins file it reads the pin out of the locked source, pulls the four `targets` hashes from that release's `SHA256SUMS`, and rewrites `annotate-pins.json`. It goes away with the workaround.

---

### macOS 26 ignores `launchctl` PATH for LaunchServices — `node`/`npx` symlinked into `/usr/local/bin`

- **Opened**: 2026-05-15
- **Last reproduced**: 2026-05-15

Executor.app's MCP stdio sidecars inherit their PATH from LaunchServices (`/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin`), so bare `npx ...` MCP source commands fail to resolve. On macOS 26 both `launchctl setenv` (via a LaunchAgent) and `launchctl config user path` are silently ignored by LaunchServices — verified empirically via `/tmp/slack-mcp-trace.log` after a rebuild plus logout/login.

Workaround, in two parts:

- `system.activationScripts.extraActivation` in `darwin/system.nix` symlinks `/opt/homebrew/bin/{node,npx}` into `/usr/local/bin`. Note the attribute name matters — nix-darwin silently drops custom `activationScripts` names, so this has to hang off `extraActivation`.
- `node` is listed explicitly in `brews` in `darwin/homebrew.nix`. It used to arrive only as a transitive dep of `agent-browser`/`bitwarden-cli`, which means `cleanup = "zap"` would have removed the symlink targets had either formula stopped depending on it.

**Retest**: drop the `extraActivation` block, run `just c` and rebuild, then log out and back in and confirm an `npx`-based MCP server still starts under Executor.app. If it does, macOS honors the LaunchServices PATH again and both parts can go (keep `node` in `brews` if global npm CLIs are still in use — see below).

**Note**: `node` in `brews` also backs the imperative global npm packages under `/opt/homebrew/lib` (currently `@dmmulroy/overseer`, `@google/gemini-cli`, `executor`). Those are not managed by this config at all; nothing here installs or pins them.

---

---

## Closed

### atuin 18.23.0 — `doCheck = false` because its bash e2e tests time out in the nix sandbox

- **Opened**: 2026-10-19
- **Closed**: 2026-11-03
- **Resolution**: sidestepped, not upstream-fixed. After `nix flake update nixpkgs`, atuin 18.24.4 is in cache.nixos.org for aarch64-darwin, so the check phase no longer runs locally. Removed the `programs.atuin.package` override in `home/cli/default.nix`. If a future nixpkgs bump lands on a rev where atuin isn't cached, expect the same e2e timeouts and reapply the override.

Was: atuin 18.23.0 wasn't cached for aarch64-darwin, so it built locally and every e2e test that drives atuin through bash (bash-preexec in a pty) timed out in the nix sandbox (`e2e_capture`, 13 `e2e_pty` cases). The workaround set `programs.atuin.package` to `pkgs.atuin.overrideAttrs {doCheck = false;}`.

---

### tmux 3.7c on darwin — `--enable-jemalloc` added because nixpkgs passes no jemalloc flag

- **Opened**: 2026-08-24
- **Closed**: 2026-08-28
- **Upstream fix**: [NixOS/nixpkgs@56d4d71](https://github.com/NixOS/nixpkgs/commit/56d4d710b) ("tmux: fix darwin build", 2026-08-23). `pkgs/by-name/tm/tmux/package.nix` now passes `--enable-jemalloc` and pulls in `jemalloc` on darwin itself, so stock `pkgs.tmux` builds and links `libjemalloc.2.dylib`. Removed the `programs.tmux.package` override in `home/tmux/default.nix`; `just c` passes.

Was: `nix build` of `tmux-3.7c` failed on aarch64-darwin with `configure: error: must give --enable-jemalloc or --disable-jemalloc`. tmux 3.7's configure refuses to guess on macOS: it warns that the system `calloc(3)` "appears not to correctly zero allocations in some circumstances" and makes the caller pick. Nixpkgs-unstable passed neither flag, so every darwin build aborted at configure. Linux was unaffected — the check is darwin-only. The workaround set `programs.tmux.package` to `pkgs.tmux.overrideAttrs` adding `jemalloc` to `buildInputs` and `--enable-jemalloc` to `configureFlags`, guarded by `pkgs.stdenv.hostPlatform.isDarwin`.

---

### Homebrew `herdr` — vendored `libghostty-vt` zig build fails with `DarwinSdkNotFound` in nix sandbox

- **Opened**: 2026-07-03
- **Closed**: 2026-07-15
- **Resolution**: upstream fixed. Nixpkgs-unstable now carries `herdr` 0.7.3, and both a substituted build and a forced source rebuild (`nix build --rebuild ...#legacyPackages.aarch64-darwin.herdr`) complete inside the nix sandbox — no more `DarwinSdkNotFound`. Retired the workaround: dropped `herdr` from the `brews` list in `darwin/homebrew.nix` and added `herdr` to `home.packages` in both `hosts/mbp/home.nix` and `hosts/m4mini/home.nix`.

Was: nixpkgs carried `herdr` 0.7.1, but building it invoked a vendored `zig build` for `libghostty-vt` that called `std.zig.LibCInstallation.findNative` and failed with `error: DarwinSdkNotFound` — zig couldn't locate the macOS SDK inside the nix build sandbox. Installed via the Homebrew `herdr` formula (prebuilt bottle) instead until upstream packaging fixed the SDK lookup.

---

### `doCheck = false` on `mactop` — `TestHeadlessIntegration` fails in nix sandbox

- **Opened**: 2026-05-16
- **Closed**: 2026-07-15
- **Resolution**: sidestepped, not upstream-fixed. `mactop` was dropped from `environment.systemPackages` in `darwin/system.nix` entirely, so the override is no longer needed. If `mactop` is ever reintroduced, expect the same failure and reapply the override (or run its build with `doCheck = false`) unless upstream has moved the test off `$HOME`.

Was: `darwin/system.nix` wrapped the aarch64-darwin `mactop` package in `(mactop.overrideAttrs (old: {doCheck = false;}))` because its `TestHeadlessIntegration` writes to `$HOME`, which fails in the Nix build sandbox where `/homeless-shelter` is read-only.

---

### Pin `llm-agents` to 93c592a — `agent-browser-0.27.1` pnpm-deps OOM on darwin

- **Opened**: 2026-06-02
- **Closed**: 2026-06-26
- **Resolution**: sidestepped, not upstream-fixed. `agent-browser` was dropped from `inputs.llm-agents.packages.*` on both darwin hosts (`hosts/mbp/home.nix`, `hosts/m4mini/home.nix`) and added to the shared Homebrew `brews` list in `darwin/homebrew.nix`. Homebrew core ships the same `agent-browser 0.30.1` as a bottled formula, so no local pnpm build runs. The `llm-agents` input is now unpinned and tracks upstream HEAD.

Was: `flake.nix` pinned `inputs.llm-agents.url` to `93c592a1bf2bfcb7e72b9a5344611efcf72917db` because every rev newer than `93c592a` (confirmed broken: `2f2a2d3`, `a418d27`, `02eaebc`, `05f2ea6`) SIGKILLed `agent-browser-dashboard-pnpm-deps` at finalization on darwin. The fixed-output `pnpm install` derivation got killed by the kernel right after `added 1136, done`. Subsequent upstream packaging changes through 0.30.1 did not fix it. If we ever want `agent-browser` back inside the nix closure, recheck this against a future `llm-agents` rev (and reintroduce the `inputs.llm-agents.packages.*.agent-browser` line on both hosts).

---

### `--force-cleanup` on `brew bundle` — homebrew requires non-interactive opt-in

- **Opened**: 2026-06-03
- **Closed**: 2026-06-18
- **Upstream fix**: [lnl7/nix-darwin@bb9c29c](https://github.com/lnl7/nix-darwin/commit/bb9c29c) ("homebrew: address bundle command new CLI flag requirements", 2026-06-17). The module now emits `--force-cleanup` (uninstall) or `--zap --force-cleanup` (zap) itself.

Was: workaround appended `extraFlags = ["--force-cleanup"]` under `onActivation`. Removed once locked nix-darwin advanced to `a1fa429` (which contains `bb9c29c`); `just c` then ran the Homebrew bundle step cleanly.

---

### Write `~/.homebrew/trust.json` from `homebrew.taps` — Homebrew 6.0 tap-trust opt-in

- **Opened**: 2026-06-12
- **Closed**: 2026-06-18
- **Upstream fix**: [lnl7/nix-darwin@cd7cf09](https://github.com/lnl7/nix-darwin/commit/cd7cf09) ("homebrew: set `trusted` flag in Brewfile directly", 2026-06-17). The module now exposes per-tap/brew/cask `trusted` options that emit `, trusted: true` in the Brewfile.

Was: workaround wrote `~/.homebrew/trust.json` from `config.homebrew.taps` via `system.activationScripts.extraActivation`. Replaced with per-tap `trusted = true;` in `homebrew.taps`; the old activationScript and `homebrewTrust` let-binding were removed. Imperative taps (e.g. `grafana/grafana`, `docker/tap`) are still trusted via the leftover `~/.homebrew/trust.json` from the prior workaround — if/when that file is removed, those taps must be re-trusted with `brew trust` per-machine.
