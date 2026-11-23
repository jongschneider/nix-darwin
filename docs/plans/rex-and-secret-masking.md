# Rex navigation + bounded Pi secret masking

Status: approved; source changes staged in the two working trees (not Git-staged). No live activation or commits. See `docs/research/rex-masking-implementation.md` for checks and remaining verification.

## Outcome

1. Keep your Rex shortcuts, make their source reproducible, and let Ctrl+h/j/k/l navigate Neovim splits before crossing to multiplexer panes.
2. Verify whether Pi applies your existing masking rules. If not, add a tested extension that masks matching `read` results before they enter model context.

No new worktree manager, skill manager, web tooling, or Executor changes in this batch.

## Facts and constraints

- Rex config currently lives at `~/.config/rex/init.lua`, outside the Nix repo. It includes Ctrl+b, Cmd+s, Alt navigation, and a repeat mode; preserve these.
- Neovim navigation lives in `home/nvim/config/after/plugin/herdr_nav.lua`. It handles Neovim → Herdr → tmux, but not Rex. Its late-loading bindings override plugin mappings.
- Pi managed files live in a separate Git repository, `~/.config/pi-config`. Keep extensions and masking rules there; do not move credentials or sessions into Nix.
- `cloak.json` is enabled, but no masking extension appeared in the installed extension directory. This suggests a gap, not proof that no other integration masks output.
- Local Pi extension dependencies target `@mariozechner` 0.66.x; upstream uses `@earendil-works`, and running Pi is 1.6.0. Validate the installed API and package exports before porting. Do not blindly change every extension import or upgrade the workspace.
- **Resolved discovery issue:** `rex` is not on this agent shell's PATH, but its CLI was found at `/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex`. Existing and proposed configs both pass that CLI's check. Live navigation still needs verification after approved activation.
- Existing unrelated work must remain untouched: this Nix worktree currently has a modified `flake.lock`; pi-config has untracked extensions/skills, including herdr-agent-state. Do not stage or rewrite them incidentally.

## Proposed design

### A. Nix owns Rex source, not Rex runtime state

New module and files:

- `home/rex/default.nix`: install only the managed Lua paths via Home Manager.
- `home/rex/init.lua`: bootstrap the namespaced modules.
- `home/rex/config/keymaps.lua`: preserve existing bindings and repeat mode.
- `home/rex/config/navigation.lua`: foreground-aware Ctrl+h/j/k/l bindings.
- `home/default.nix`: import the new module.

Use a distinct Lua namespace such as `jschneider`, adjusting the example file layout accordingly during implementation. Own individual files rather than the entire Rex config directory; leave generated files alone.

Initial scope deliberately excludes app preference defaults, theme imports, client remote-control settings, and automatic server restarts. The current local Lua does not encode those preferences, and copying his would change your UI without a stated need.

Migration:

1. Save the current mutable init.lua to a timestamped backup outside the managed paths.
2. Reproduce its bindings in the new source; inspect the complete keymap diff.
3. Run Nix evaluation/build checks without switching the system.
4. After deployment approval, activate Home Manager configuration, validate Rex config, and explicitly reload it. Do not force-overwrite the existing init.lua silently.

### B. One owner for Neovim navigation

Preferred integration: smart-splits with verified Herdr/Rex backends and an explicit tmux fallback. Preserve standalone Neovim behavior and Herdr-first behavior when it is the inner multiplexer.

Likely touched files:

- `home/nvim/config/lua/plugins/smart-splits.lua` (new).
- `home/nvim/config/after/plugin/herdr_nav.lua` (replace conflicting mappings with the chosen single integration).
- Neovim dependency/lock files only if required by the repo's plugin management conventions.

Do not leave both the old late-loaded mappings and new plugin mappings active. Verify backend support and installed APIs before choosing exact plugin revisions. If the proposed backend cannot preserve tmux or nested behavior, stop and propose a smaller extension of the existing navigation module instead of silently dropping support.

Rex-side behavior:

- Foreground Vim/Neovim: pass the key to the editor.
- Other processes: focus the adjacent Rex pane.
- No adjacent pane: let the terminal receive the key, preserving shell Ctrl+l.
- Explicit Ctrl+b/Cmd+s pane-focus bindings remain direct navigation commands.

### C. Masking is a narrow output transformation

First audit the running extension inventory and documented Pi `tool_result` semantics without opening real credential files. Confirm whether any existing extension applies cloak rules and whether transformed content is used for subsequent model requests and persisted tool results.

If missing, add `agent/extensions/pi-cloak/` in pi-config with:

- A pure rule compiler/masking module.
- A thin Pi adapter that transforms only textual `read` results.
- Synthetic fixtures and automated tests.
- A short README defining the coverage boundary and failure behavior.

Reuse your existing `agent/cloak.json` schema and review its effective matching behavior. File globs, path normalization, multiline matching, replacements, and `tryAllPatterns` must have explicit tests; do not assume upstream semantics from names alone.

Safety properties:

- Do not modify the source file or echo original content in notifications/logs.
- Preserve non-text result blocks and nonmatching content.
- For malformed configuration or invalid regexes, block textual `read` results with a clear, non-secret diagnostic rather than silently forwarding unmasked content. Keep that behavior limited to this tool boundary and test recovery.
- Do not introduce a global package-scope migration or blanket dependency upgrade to make one extension compile. If a small compatible adapter is impossible, return with a separate compatibility proposal.

**Coverage:** matching text from the built-in `read` tool only. This does not protect shell output, MCP tools, user-pasted secrets, prior history, arbitrary custom tools, or source files from access. Do not label it a security sandbox or complete secret-leak prevention. Broader interception is out of scope and requires a separate design.

## Implementation sequence and acceptance gates

### Slice 1 — compatibility and baseline

- Locate the installed Rex CLI using the actual installation/environment; read its generated guide and inspect the installed navigation API.
- Run non-mutating baseline config checks; record existing keymaps.
- Read the current Pi extension docs and relevant examples in full before writing the adapter.
- Audit extension loading and establish the masking gap using synthetic content.
- Establish the current pi-config typecheck result before edits.

Done when exact supported Rex/Pi APIs are known and existing failures are distinguished from new work. If Rex cannot be located, pause that slice rather than installing or updating it without approval; the masking audit can proceed independently.

### Slice 2 — reproducible Rex config + focus handoff

- Add the Nix module and Lua modules, preserving shortcuts.
- Add the single Neovim navigation integration and remove conflicting bindings.
- Evaluate/build affected host configurations; run formatting and Rex config validation.

Acceptance tests after explicit deployment/reload approval:

| Scenario | Expected behavior |
| --- | --- |
| Neovim has another split in that direction | Move inside Neovim, not Rex |
| Neovim is at an edge beside another Rex pane | Focus the neighboring Rex pane |
| Shell has a neighboring pane | Ctrl+h/j/k/l moves pane focus |
| Shell is at the outer edge | Key falls through; Ctrl+l still clears |
| Neovim runs inside Herdr within Rex | Inner multiplexer gets navigation first |
| Neovim runs in tmux without Herdr/Rex | Existing tmux handoff remains functional |
| Neovim runs without any multiplexer | Only editor splits move |
| Existing prefixes, splits, repeat mode, tabs, zoom | No regressions |

Do not manufacture successful live-test results when a runtime is unavailable; report the untested cases.

### Slice 3 — bounded masking

Write synthetic tests for:

- `.env`/vars assignments, JSON auth-like keys, and configured TOML token patterns.
- Absolute, relative, home-expanded, and symlinked paths.
- Multiple matches and multiline files; replacement groups and configured mask length.
- Nonmatching files/values, empty content, non-text result blocks, and disabled mode.
- Invalid JSON, invalid regex, missing configured rules file, reload, and recovery.
- An integration fixture proving the outbound model-visible result is transformed without modifying disk content.
- A negative-control shell result showing the explicitly unsupported path remains outside coverage.

Use only fake tokens. Confirm the installed Pi hook's persistence behavior and document any unmasked local-history implications. Run tests and the pi-config typecheck; distinguish pre-existing API/dependency failures from regressions.

Done when tests pass against the supported API, configuration failures never silently pass raw read text, and coverage limitations are visible in the docs.

## Deployment and rollback

This approval gate authorizes code and tests, not a system switch, app restart, Pi reload, or committing changes. Report the validated diffs first and ask before live activation.

- Rex: restore the saved mutable config or activate the previous Home Manager generation, then validate and explicitly reload Rex.
- Neovim: restore the prior single navigation module and remove the new plugin mapping/config through a targeted patch. Do not reset unrelated changes.
- Pi: disable/unlink only the new masking extension and reload after approval. Make clear that disabling it removes its masking coverage. Preserve auth/session files and all unrelated extensions.
- Never delete files with `rm`; use backups or trash where appropriate.

## Deliverables

- Reviewed Nix/Rex/Neovim diff in this repository.
- Separate reviewed masking extension/tests/docs diff in pi-config.
- Recorded checks, remaining runtime gaps, and exact activation/rollback commands.
- No commits, upstream package upgrades, Executor changes, or unrelated flake-lock edits.

## Decision requested

Approve this bounded implementation plan, or annotate changes. Defaults are: preserve your shortcuts; manage only Rex Lua source in this batch; preserve Herdr/tmux navigation; implement read-only masking with explicit fail-closed handling at that boundary; require a separate go-ahead for live activation.
