# Ideas from dmmulroy's dotfiles

Reviewed 2026-11-21. Upstream is pinned to `5777a9f5c5f20d7ded1513a62261cc55c85f62dd`. This is a source/configuration comparison, not a runtime compatibility test. No configuration was changed for this investigation.

Source links below use this pinned [repository root](https://github.com/dmmulroy/.dotfiles/tree/5777a9f5c5f20d7ded1513a62261cc55c85f62dd). Paths are relative to it unless otherwise stated. Local comparisons cover this Nix repository, `~/.config/rex/init.lua`, `~/.config/pi-config`, `~/.pi/agent/settings.json`, and the installed skill directory names. A skill existing on disk does not prove its version or active invocation policy matches upstream.

## Main conclusion

Keep Nix/Home Manager and your separate pi-config repository. Borrow individual integrations and workflows, not `dot`, Stow, Fish, or the imperative update system. His `dot` is a custom management script; the repo does not require adopting it to use the useful configurations.

## Highest-value candidates

### 1. Rex + Neovim navigation — adopt/adapt first

Your Rex config binds Ctrl+h/j/k/l directly to pane focus. His checks the foreground process: when it is Vim/Neovim, the key reaches the editor; otherwise Rex moves focus, allowing the key through at the outer edge if focus did not move. His Neovim uses smart-splits with both Herdr and Rex backends, ordered Herdr first for nested use.

This fills a real gap: your Neovim integration currently handles Herdr/tmux, not Rex. Preserve your Ctrl+b and Cmd+s bindings rather than copying his Ctrl+semicolon prefix. Replace conflicting navigation mappings instead of stacking a second set.

Sources: [Rex smart_splits.lua](https://github.com/dmmulroy/.dotfiles/blob/5777a9f5c5f20d7ded1513a62261cc55c85f62dd/home/.config/rex/dmmulroy/smart_splits.lua), [Neovim smart-splits.lua](https://github.com/dmmulroy/.dotfiles/blob/5777a9f5c5f20d7ded1513a62261cc55c85f62dd/home/.config/nvim/lua/plugins/smart-splits.lua).

Local: `~/.config/rex/init.lua`, `home/nvim/config/after/plugin/herdr_nav.lua`.

Effort: medium; requires testing focus, shell Ctrl+l, nested multiplexers, and installed Rex API compatibility.

### 2. Make Rex reproducible — adapt the split, not all preferences

His Lua is modular: bootstrap, actions, keymaps, resize mode, smart navigation, theme import. A separate `macos-defaults.conf` describes app-owned settings such as font, Option-as-Alt, sidebar, and sequence hints. Config changes are validated and explicitly reloaded.

Your Rex config is currently a standalone mutable file outside this Nix repo. Add a `home/rex` module for Lua and use the appropriate nix-darwin custom defaults or carefully scoped activation for app preferences. Keep app-generated theme IDs/state out of immutable files. Validate with `rex config check` before reload. His preference keys were extracted from the app binary: treat them as version-sensitive, not a stable documented API. Do not blindly enable remote client control or automatic server restart merely because he does.

Sources: `home/.config/rex/{AGENTS.md,init.lua,macos-defaults.conf}`, `home/.config/rex/dmmulroy/`, `dot` Rex setup/update functions.

Effort: small–medium.

### 3. Pi skill-toggle UI — likely useful given your inventory

`/toggle-skills` changes whether skills are agent-invocable or manual-only. It has inventory, planning, frontmatter patching, and an atomic writer, rather than being a shell rename trick. You have many installed skills, including overlapping names such as grill-me/grilling and multiple writing/review helpers. This could make selection more intentional.

Important: this is invocation policy, not uninstalling skills. It edits skill files. Test with symlinked, Git-managed, package-owned, and read-only Nix-store paths before adoption; decide whether overrides should instead be tracked separately. Compare current Pi built-ins before adding an extension that duplicates native functionality.

Source: `home/.pi/agent/extensions/pi-skill-toggle/src/`, especially `index.ts`, `apply/`, and `discovery/`.

Effort: small–medium, in pi-config rather than the system flake.

### 4. Secret masking: configuration exists locally, implementation appears absent

You have `cloak.json`, but the local extension directory contains answer, git-interceptor, herdr-agent-state, and trash-interceptor—not pi-cloak. His pi-cloak reads that configuration and transforms text from `read` tool results.

Worth investigating before assuming your config protects anything. Crucial limitation: his hook explicitly handles only `read`, not bash output, arbitrary MCP tools, or every path by which secrets can reach a provider. This is defense in depth, not a sandbox or complete data-loss prevention system.

Source: `home/.pi/agent/extensions/pi-cloak/index.ts` (`tool_result` handler); local `~/.config/pi-config/README.md` and extension inventory.

Effort: small–medium; test representative secrets and bypass paths without using real credentials.

### 5. Pi Web Tools — useful missing capability

His Pi documentation references the separate `git:github.com/dmmulroy/pi-web-tools` package. Its current README documents `webfetch` for public URL-to-Markdown/text/HTML/image fetching and `websearch` using an Exa or Parallel MCP-compatible endpoint. Fetch needs no search endpoint; search does. Private/local URLs are blocked, so this is not an internal-company-document fetcher.

Your configured packages do not include it; this investigation had to use curl for GitHub. A native fetch/search interface would improve research ergonomics. Review package source, pin a revision, and keep endpoint credentials out of the Nix store.

Sources: pinned `home/.pi/{README.md,AGENTS.md}` and [external package README](https://github.com/dmmulroy/pi-web-tools/blob/main/README.md). The external README was read from main, not from the pinned dotfiles revision; old browser-profile commentary in the pinned AGENTS file should not be treated as current package behavior.

Effort: small for fetch, additional endpoint/account setup for search.

## Useful next tier

### Save assistant responses

`/save-md name` saves the latest assistant response on the active session branch, excludes thinking/tool calls, refuses overwrite, and queues the saved path into the next turn's context. Nice companion to your Markdown/Plannotator workflows; check overlap with current Pi export commands first.

Source: `home/.pi/agent/extensions/save-md/README.md` and its implementation/tests.

### Herdr attention queue

He sets `agent_panel_sort = "priority"`, `status_indicators = "symbols"`, in-app top-right toasts, muted sounds, and 50 MiB scrollback per pane. You use terminal toasts and visible agent labels. Priority ordering is worth trying if several agents compete for attention; retain your notification delivery preference. More scrollback costs memory per pane.

Do NOT copy `experimental.pane_history = true` casually. His config explicitly warns saved output can contain secrets; yours deliberately has it false.

Source: `home/.config/herdr/config.toml`; local `home/herdr/config.toml`.

### Herdr codemode SDK integration

His extension exposes SDK operations with deferred discovery: one small search tool, operation signatures on demand, explicit wait timeouts, and lazy runtime startup inside Herdr. Useful for multi-step pane/agent automation without large CLI output or loading every schema on every turn.

However, it vendors an unpublished SDK and pins its runtime dependencies. That creates a maintenance obligation. Your existing Herdr CLI skill may be enough; try only if automation is frequent. Native Pi codemode and Executor's execute runtime are distinct systems; do not assume interchangeable APIs.

Source: `home/.pi/agent/extensions/herdr-codemode/README.md`, package and vendoring metadata.

### Resume after compaction

His extension sends a steering message after compaction, directing the agent to recover context from the active JSONL parent chain and continue. Potentially helpful for stalled long-running sessions. But it changes behavior after every successful compaction, including manual ones, and rereading history costs tokens. Test whether current Pi already supplies sufficient continuation; prefer an opt-in policy over blindly auto-continuing.

Source: `home/.pi/agent/extensions/continue-after-compaction.ts` and its tests.

### Runtime doctor

Borrow the distinction between declarative build checks and live health checks. `just check` validates your Nix setup but does not establish that Rex loaded config, Pi extensions import, MCP connections authenticate, or Herdr plugins are linked to the running server. Add a non-mutating `just doctor` that reports these states and targeted repairs. Do not make it print credentials or silently update tools.

Source: `dot` (`cmd_doctor`, Rex config validation); local `justfile`, `home/herdr/default.nix`.

### Git quality of life

Consider `rerere.enabled`, `rebase.updateRefs`, `fetch.writeCommitGraph`, branch sorting by recency, and optionally `core.fsmonitor`. Your config already prunes fetches, uses rebase autostash, and has zdiff3. Rerere reuses recorded conflict resolutions: review reused results. updateRefs can move other local branch refs during rebases, which matters for stacked branches. Fsmonitor needs runtime/platform evaluation.

Skip his destructive `nuke` alias (it clears the stash), identity, credential helper paths, signing key, and work-directory assumptions. Signing is an independent decision, not a copy-paste setting.

Source: `home/.config/git/config`; local `home/git/default.nix`.

## Skills

Worth reading/adapting:

- **writing-for-agents**: explicit trigger pointers, progressive disclosure, checkable completion criteria, and pruning duplicate instruction text. Particularly relevant to your growing skill inventory. It is manual-only upstream; compare with your existing writing-great-skills/write-a-skill material before installing another overlapping skill.
- **write-discoverable-code**: search-friendly names, informative types, and explanations co-located with the code where search lands. Could complement codebase-design rather than adding a global rule to every task.
- **decision-models**: typed classification questions with probabilities; code owns the final policy/truth table. Interesting for issue triage, not necessary for ordinary coding. Requires a supported authenticated classifier and Pi codemode; compare current Pi APIs before using examples verbatim.
- **worktrees**: canonical bare-root organization resembles yours, but its shell scripts and `/worktrees` extension would duplicate your gbm workflow. Borrow safety checks or adapt a UI to gbm; do not introduce another owner of worktree layout.

Already present by installed directory name: bro, handoff, diagnosing-bugs, herdr, rex, plannotator-tui, show-me, grilling. No need to copy again without a version/content comparison. Your desktop tool is agent-desktop; his cua-driver is an alternative stack, not an automatic upgrade. Workday-training and recipe-diagrams are specialized workflows, low priority for this setup.

Sources: `home/.agents/skills/*/SKILL.md`; local `~/.agents/skills` inventory and zsh gbm integration.

## Already covered

- **herdr-agent-state.ts is byte-for-byte identical** to your installed extension at review time.
- **git-interceptor.ts differs only in Pi package import scope** (`@mariozechner` locally vs `@earendil-works` upstream), not behavior. Avoid an untested scope migration.
- Herdr annotate and vim navigation plugins already exist in your Nix-managed setup; you also have a custom session picker and repo-workspace naming plugin.
- Catppuccin Macchiato and MonoLisa are already established locally.
- Your pi-config repository already separates managed extensions/skills/themes from auth and session state and has a typecheck command. Borrow per-extension npm workspaces only when the extension count/dependencies justify it.

## Executor: evidence and limits

The pinned `home/.config/rex/AGENTS.md` explicitly references Superlogical documentation tools through Executor: docs search/read/list, changelog search/read, and feedback search/read. That is an interesting integration to connect if available to your account, particularly while configuring Rex.

But the pinned tree does **not** contain his Pi `settings.json`, `mcp.json`, Executor connection configuration, or an executor.sh setup script. AGENTS/README references are not proof that all those tools/packages were active at this commit. Exact endpoints, integrations, permissions, and credentials cannot be reconstructed from this snapshot.

You already have Executor tools in this session and pi-mcp in your Pi package list; this research did not inspect external service connections or invoke their APIs. A sensible separate follow-up is a read-only Executor integration inventory and comparison: keep Linear/Jira/Bitbucket/Yaak integrations, add Superlogical documentation only if available and useful, and review per-integration write permissions. Do not replace existing connections based on an assumed upstream setup.

## Skip unless a concrete need appears

- Stow/Homebrew/Fish/bootstrap and self-updater: use Nix equivalents, retain ownership boundaries and pins.
- Private gateway: built around identity-protected inference gateways; unnecessary for your working openai-codex setup unless you need comparable enterprise endpoints.
- Cloudflare Paste commands: tied to Access authentication and his publishing service; portable `/save-md` is more immediately useful.
- Cloudflare deployment/worker guards: domain-specific policy, not general coding safety.
- Whimsical integration: another external diagram service; you already have tldraw and visual-explainer.
- Twitch chat integration, training automation, and personal app/font/window preferences: not generic workflow improvements.

## Suggested adoption order

1. Rex/Neovim smart navigation and version-controlled Rex config.
2. Audit/implement secret masking and test its stated boundaries.
3. Evaluate Pi skill-toggle and reduce overlapping auto-invocable skills.
4. Add public-web fetch/search and optionally save-md.
5. Add live `just doctor` checks and selected Git options.
6. Trial Herdr priority ordering; consider codemode SDK integration only after a concrete automation use case.

Decisions remain with the user; none of these are implementation approvals.
