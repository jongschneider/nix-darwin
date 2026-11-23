# Rex + masking implementation status

Source changes only. No system switch, Rex/Pi reload, Neovim plugin installation, credentials access, provider request, or commit was performed. Existing unrelated `flake.lock` edits and pi-config untracked work were left untouched.

## Changes

Nix repository:

- `home/rex/{default.nix,init.lua,jschneider/keymaps.lua,jschneider/navigation.lua}`: own individual source paths, retain existing keymap, defer bare navigation to editors and inner Herdr/tmux, focus neighboring shell panes, pass through at edges/failures.
- `home/default.nix`: import module.
- `home/nvim/config/lua/plugins/smart-splits.lua`: pinned core + Herdr/tmux/Rex backends. Unlike upstream's example, retain a tmux backend and prioritize inner multiplexers before Rex. Rex binary fallback covers the local app-bundled CLI absent from PATH.
- `home/nvim/config/after/plugin/herdr_nav.lua`: single late-loaded mapping owner delegates to smart-splits.
- `home/rex/test-navigation.lua`: mocked navigation and mapping tests.
- `home/rex/README.md`: migration, validation and rollback.

Separate repository `~/.config/pi-config`:

- `agent/extensions/pi-cloak/src/{index.ts,masking.ts}`: tested, read-result-only masking with explicit failure diagnostics that do not quote exceptions or original text.
- `agent/extensions/pi-cloak/test/`: pure-engine and actual adapter-registration tests with synthetic inputs.
- `agent/extensions/pi-cloak/package.json`: empty extension manifest, with source under `src/` and no top-level index. Thus intentionally not auto-discovered. Enabling requires changing the manifest to `["./src/index.ts"]` after approval.
- README documents semantics and bypass paths. Existing masking rules are unchanged.

## Checks actually run

- Existing pi-config typecheck before changes: pass.
- Updated pi-config `npm run check`: pass; no package upgrades needed.
- Masking tests: 8 passed. Covers multiline assignments, fake JSON/TOML secrets, rule ordering, fixed length, disabled mode, path aliases/symlinks, non-text preservation, missing/broken config, recovery, disk preservation, negative-control bash bypass, and actual adapter registration/downstream synthetic projection.
- Rex baseline: 56 bindings, one mode; passes installed CLI config check.
- Proposed Rex source: 56 bindings, one mode; passes installed CLI config check.
- Headless Neovim mock tests: pass for foreground editor/inner-mux passthrough, shell focus, outer edge, failed API calls, and mapping dispatch.
- Nix parse checks: pass.
- `nix flake check "path:$PWD" --no-build --offline`: pass for the compatible Darwin checks; reports both Darwin host configurations with builds skipped. Incompatible systems were omitted. This is not a full system build or Linux runtime test.
- Git whitespace check: pass.

## Still required before claiming runtime acceptance

- Full build for the intended host, and review the diff in each repository.
- After explicit activation approval: back up/move aside the mutable Rex config, switch the reviewed generation, install the pinned Neovim plugins using its normal manager, inspect the resolved Rex keymap, and explicitly reload.
- Exercise actual editor splits, shell edge Ctrl+l, Rex edge handoff, existing tmux, nested Herdr/Rex, and standalone Neovim. Mock tests and config checks do not establish end-to-end correctness or backend compatibility.
- Validate masking in an isolated session on the actual running Pi 1.6.0, including final model-context projection and session persistence. Current adapter test uses workspace dependencies and synthetic downstream projection, not an actual provider request or session file. Current docs support the hook timing, but that is not a substitute for this runtime test.
- No existing history is sanitized. Read streaming updates, bash, MCP, images, custom details, user messages, unloaded-extension failures, and other extensions remain outside the stated protection boundary.

## Primary references consulted

- Installed Pi 1.6.0 `docs/extensions.md`: legacy aliases, discovery, hook timing and returned-result chaining.
- Installed Rex generated skill guide, `config check`/API help, and [Lua reference](https://www.superlogical.com/rex/docs/reference/lua).
- [smart-splits core](https://github.com/smart-splits-nvim/smart-splits.nvim), [Rex backend](https://github.com/rawnly/smart-splits-backend-rex), [Herdr backend](https://github.com/adriankarlen/smart-splits-backend-herdr), [tmux backend](https://github.com/smart-splits-nvim/backend-tmux). Exact implementation revisions are pinned in the plugin source.

Next gate: review source changes; authorize isolated runtime testing and live deployment separately. Nothing here implies activation approval.
