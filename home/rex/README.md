# Rex source configuration

Home Manager owns `~/.config/rex/init.lua` and the `jschneider/` namespace only. All existing Ctrl+b, Cmd+s, Alt, tab, split, zoom and repeat-mode bindings are retained. Only bare Ctrl+h/j/k/l changes: pass through to editors and inner Herdr/tmux; otherwise focus the neighbor, passing through at the outer edge or on process/API lookup failure.

Neovim uses pinned smart-splits v3 and Herdr/tmux/Rex backends. The existing late-loaded `after/plugin/herdr_nav.lua` remains the sole mapping owner; plugin configuration creates no competing keymaps. Herdr and tmux keep their existing multiplexer-side navigation integration. The tmux backend loads eagerly as required by its documentation.

Rex was found at `/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex`. Neovim's Rex backend uses that fallback when `rex` is absent from PATH. It does not install or update Rex. A different application location needs a deliberate bin adjustment.

## Checks (from repo root)

```sh
'/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex' config check "$PWD/home/rex/init.lua"
nvim --headless -u NONE -l home/rex/test-navigation.lua
nix flake check "path:$PWD" --no-build --offline
```

The Lua test mocks process/focus responses and Neovim dispatch. It does not substitute for live split navigation. Real behavior in standalone Neovim, tmux, Rex, and nested Herdr must still be verified after approved activation. No plugin installation or active-app reload was performed during implementation.

## First deployment (separate approval required)

1. Inspect/stage only intended repository changes. `flake.lock` had unrelated changes before this work; leave them alone.
2. Build the target host configuration without switching. Untracked module files must be included in the source (or use the explicit `path:` flake form as above).
3. Back up the existing mutable init file, then move it aside; this module deliberately does not use `force`:

```sh
stamp=$(date +%Y%m%d-%H%M%S)
mv "$HOME/.config/rex/init.lua" "$HOME/.config/rex/init.lua.pre-nix-$stamp"
```

4. Switch to the reviewed Home Manager/system generation. If switching fails, move the backup back immediately.
5. Validate with `rex config check` using the bundled CLI if needed, inspect `rex keymap`, and explicitly reload only after confirming the diff. Neovim will need the new pinned plugins installed through its normal plugin manager before using the replacement mappings.
6. Test Neovim internal splits, Rex edge handoff, shell Ctrl+l at the outer edge, inner Herdr priority, existing tmux navigation, prefixes/repeat mode, and standalone Neovim.

Rollback: switch to the previous generation or restore the saved mutable config (move the managed symlink aside first), restore the old Neovim mapping source with a targeted patch, then validate and reload. Do not reset unrelated work, delete with `rm`, or restart servers automatically.
