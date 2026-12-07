# Handoff: configuration migration progress

## Goal and working context

Continue selectively adopting useful integrations from another engineer's dotfiles while retaining Nix/Home Manager, the existing worktree manager, and a separate Pi configuration repository. The user requested a progress handoff, not additional implementation.

Repositories (resolve relative to the user's home directory; avoid assuming a particular username):

- Nix configuration: `~/.config/nix-darwin/master`.
- Pi extensions/config: `~/.config/pi-config`; selected managed paths are symlinked into `~/.pi/agent`.

No credentials were intentionally inspected or changed. Use synthetic values for masking tests. Do not copy real auth/session contents into responses or artifacts.

## Authoritative artifacts — read rather than duplicate

In the Nix repository:

- `docs/research/dmmulroy-dotfiles.md`: detailed adoption comparison and recommended priorities.
- `docs/plans/rex-and-secret-masking.md`: user-approved bounded implementation plan. Its activation status is historical; see updates below.
- `docs/research/rex-masking-implementation.md`: source changes, checks, limitations and references, written before user deployment. Some pending items have since been exercised below.
- `home/rex/README.md`: migration/check/rollback instructions.

In pi-config:

- `agent/extensions/pi-cloak/README.md`: masking semantics, failure behavior, coverage limits and enablement status.
- Extension implementation/tests and current diff are authoritative; do not reproduce them in the handoff.

Upstream reviewed snapshot:
`https://github.com/dmmulroy/.dotfiles/tree/5777a9f5c5f20d7ded1513a62261cc55c85f62dd`

Visual decision aid: `~/.agent/diagrams/dotfiles-adoption.html` (source alongside it). It reflects proposal-time status, not all subsequent deployment progress.

## Completed and committed

- Nix commit `38bb96b`: `feat(rex): manage configuration and add editor-aware navigation`.
- pi-config commit `c2625ab`: `feat(cloak): add disabled read-result masking extension`.
- Both commits were explicitly approved by the user, with an exact file list. Neither was pushed by this agent.
- Earlier in the conversation, the global Pi startup default was set to provider `openai-codex`, model `gpt-6.1-sol`, thinking `medium` in `~/.pi/agent/settings.json`. This mutable setting is separate from those commits.

## Progress since the implementation-status artifact

### Rex deployed and basic navigation verified

The user ran `just s` to activate the Nix changes.

They initially reported that navigation moved only Rex panes, ignoring Neovim splits. Read-only inspection of the running server's `keymap` showed stale direct `pane.focus` bindings from the old init.lua. The installed file already contained the new modular configuration. This was a reload issue, not a demonstrated defect in the new foreground detection.

User ran the advised Rex config reload, then explicitly confirmed Neovim/Rex split navigation worked. They also confirmed Ctrl+l clears the shell at the rightmost outer split.

Rex CLI is not on this agent shell's PATH. The available binary is:
`/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex`

Key lesson: `just s` installs Rex source but does not reload the active server. Check the actual running `keymap` before changing navigation code. There is no approval to add automatic reloads/restarts.

Still not explicitly confirmed: every vertical movement, nested Herdr/Rex case, standalone Neovim, tmux regression, and all prefix/repeat-mode behavior. Do not report the entire runtime matrix as passed.

### Masking tested and globally enabled

The user launched a separate Pi invocation with the extension explicitly loaded and a synthetic `.env` fixture. They explicitly confirmed:

- Expanded `read` tool output masked the value.
- A shell comparison confirmed the source file stayed unchanged.

The first shell comparison failed because `$testdir` was unset in a different shell; using `.env` from the fixture directory passed. This was a shell-variable issue, not masking failure.

The user then explicitly approved global enablement. Changes made in pi-config:

- `agent/extensions/pi-cloak/package.json`: `pi.extensions` now includes `./src/index.ts` instead of an empty list.
- `agent/extensions/pi-cloak/README.md`: updated from staged/disabled wording to enabled status and reload/rollback instructions.

The user said they completed `/reload`. New sessions should auto-discover the extension, and the reloaded session should have it active. The agent did not independently inspect this particular live session's extension inventory after reload.

These two enablement edits are **uncommitted**. The commit title saying "disabled" describes the prior committed state, not the current working tree.

Coverage remains bounded to matching text in final built-in `read` results. Do not imply bash/MCP/history/images/streaming/custom metadata are protected. The isolated user test does not establish that historical session files were sanitized or prove every model/persistence path.

## Checks already recorded

Refer to the implementation-status document for commands and detail. In brief: 8 masking tests passed, pi-config typecheck passed, mocked navigation tests passed, proposed/baseline Rex configs validated, and compatible Darwin Nix evaluation passed with builds skipped. No global dependency upgrade was needed. User subsequently deployed via `just s` as noted above.

## Current Git state checked at handoff

Nix repository has unrelated staged modifications:

- `flake.lock`
- `home/herdr/plugins/annotate-pins.json`
- `scripts/open-computer-use.nix`

Do not absorb these into a migration commit, reset them, or assume this agent owns them.

pi-config has the two unstaged masking enablement edits described above. It also has pre-existing untracked work:

- `agent/extensions/herdr-agent-state.ts`
- several directories/symlinks under `agent/skills/` (inspect `git status` for exact names).

Do not stage all files. No new commit approval has been given for the enablement edits. If asked to commit, follow the commit skill, propose the message and exact file list, and wait for approval.

## Likely next steps

1. Ask what aspect of migration the user wants next; no further scope was approved beyond Rex and bounded masking.
2. If closing out this batch, inspect/review the two enablement edits and propose a scoped commit only when requested. Update historical progress documentation as appropriate without rewriting the original evidence.
3. Finish the remaining navigation/runtime acceptance cases if useful.
4. For additional adoption work, use the original research shortlist. Skill-toggle, web fetch/search, save-md, live doctor, Git preferences, and Executor inventory remain proposals, not implementation authorization.
5. Executor connections were not inventoried. Upstream references Superlogical docs integration but omits the actual connection configuration; do not invent a reconstructable upstream Executor setup.

## Suggested skills

- **diagnosing-bugs** for any new navigation/masking failures; reproduce at the real running boundary rather than trusting mocked tests alone.
- **rex** before controlling/querying Rex; its installed CLI generates the version-specific guide.
- **commit** before committing the current enablement edits; explicit approval is required.
- **plannotator-review** for code review, or **plannotator-annotate** for reviewing an updated plan/document.
- **visual-explainer** if the user wants an updated visual progress comparison; ask before preparing a new visual unless requested.
- **research** if expanding the adoption investigation rather than implementing an already understood item.

## Operational guardrails

- Use `ast-grep` first for structural code searches; `rg` for plain strings/config/logs.
- Never use `rm`; use trash/backups.
- Preserve unrelated staged and untracked work in both repositories.
- No server restart, system switch, pushing, or automatic activation simply because a prior implementation plan was approved. Distinguish the user's already completed activation from future permissions.
- Do not add AI attribution to commit messages.
