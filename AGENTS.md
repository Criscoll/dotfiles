# AGENTS.md — Dotfiles Repo Context

## Purpose

This repo manages terminal-focused configuration (dotfiles) shared across multiple machines:
- **Primary devices** — can both push and pull; changes originate here
- **Read-only devices** — can only pull from this repo; they consume config but never contribute back

The flow for read-only devices is strictly **uni-directional**: changes go from a primary device → repo → read-only device.

## The .local Config Pattern

Because some config is machine-specific (e.g. work-only aliases, work-specific env vars), the repo uses a `.local` file convention:

- Generic, shareable config lives in the standard files (`.zshrc`, `.gitconfig`, etc.) and is tracked in this repo
- Machine-specific config lives in `.local` variants (e.g. `.zshrc.local`) which are sourced by the main config file but are **not** tracked in this repo — they exist only on the individual machine

When adding config, ask: "Is this generic enough to share across all devices?" If yes → standard file. If device-specific → `.local` file.

## The Upstream Ledger (read-only machines)

For machines that cannot push to this repo, a durable **upstream ledger** tracks what's pending and what's intentionally local:

- **Location:** `$REPO_DIR/.resync-ledger.md` — gitignored, per-machine, survives `.resync/` deletion
- **Two registers:**
  - `Upstream-pending` — generic improvements made on this machine that need to be ported upstream from a primary device. Auto-closed once they land and are pulled in.
  - `Local-only` — machine-specific config that should never go to the repo. The resync skill uses this to suppress false-positive drift warnings on every run.
- **Machine mode flag:** the ledger header declares `READ-ONLY` or `READ-WRITE`. When `READ-ONLY`, no skill path will attempt `git commit` or `push`.
- **Overlay patches:** `$REPO_DIR/.resync-overlays/*.patch` — for inline edits in files that don't support a `.local` import. Captured via `git diff`, re-applied after every stow run, auto-dropped once upstream absorbs the change.

Managed entirely via `scripts/ledger.sh` inside the resync-dotfiles skill. Both the ledger and overlays dir are gitignored and must never be committed.

## How It Works (GNU Stow)

Everything under `stow-managed/` is symlinked into `~` via:
```bash
cd ~/Repos/dotfiles && stow -v -t ~ stow-managed
```

This makes the repo the shared base. Files like `~/.zshrc` and `~/.tmux.conf` are symlinks back into this repo.

**Always simulate before applying.** Run stow with `--simulate` first to preview what it will do and catch conflicts before they happen:
```bash
cd ~/Repos/dotfiles && stow -v --simulate -t ~ stow-managed
```

Note: stow must be invoked from the repo root with the bare package name (`stow-managed`). Passing a full path (e.g. `~/Repos/dotfiles/stow-managed/`) causes a "Slashes are not permitted in package names" error.

### This Repo Is Not the Exclusive Owner of Config

Some directories on a machine contain a mix of symlinks — some pointing into this repo, others pointing into machine-specific repos or local directories. This is intentional and expected. For example, `~/.claude/skills/` might hold:
- `resync-dotfiles/` → symlink into this repo (shared)
- `work-deploy/` → symlink into a separate work repo (machine-specific)
- `local-helper/` → a plain local file, no repo at all

The inventory script classifies symlinks that point outside this repo as `FOREIGN_SYMLINK`. These should be treated as intentionally managed by something else — never overwrite them.

### Guard Directories

Some directories need to hold a mix of **tracked files** (symlinked from this repo) and **local-only files** (untracked, machine-specific). For this to work, those directories must exist as real directories on the target machine before stow runs — if they don't exist, stow folds the whole directory into a single symlink, leaving no room for local-only additions.

Pre-create these on any new machine before running stow:
```bash
mkdir -p ~/.claude/commands ~/.claude/agents ~/.claude/skills ~/.claude/hooks ~/.gemini/config ~/.gemini/antigravity-cli ~/.pi/agent/extensions ~/.pi/agent/agents ~/.local/share/watchers
```

With a real directory in place, stow places individual file symlinks inside it. Local-only skills or agents sit alongside them as untracked regular files — the repo never sees them.

Current guard directories:
- `~/.claude/skills/` — global skills (tracked in repo) + machine-specific skills (local only); **preferred mechanism for new additions**
- `~/.claude/agents/` — global agents (tracked in repo) + machine-specific agents (local only)
- `~/.claude/commands/` — legacy; skills can be invoked exactly like commands, so prefer `skills/` for anything new
- `~/.claude/hooks/` — PreToolUse/Notification hook scripts (tracked in repo); no local-only additions expected but must be a real dir so stow links individual files
- `~/.gemini/config/` — Antigravity global config (`AGENTS.md`, `skills` symlink, `hooks.json`, `config.json` tracked in repo) + machine-local runtime files (`mcp_config.json`, `plugins/`, `projects/`)
- `~/.gemini/antigravity-cli/` — Antigravity CLI settings (`settings.json` tracked in repo) + machine-local runtime state (OAuth tokens, `brain/`, `conversations/`, `history.jsonl`, etc.)
- `~/.pi/agent/extensions/` — global pi extensions (tracked in repo) + machine-specific extensions (local only)
- `~/.pi/agent/agents/` — pi agent definitions (none tracked currently; the `scout` extension defines its profiles in code) + machine-specific agents (local only)
- `~/.local/share/watchers/` — watch-alerts watcher code (`watcher.py` + public `config.json`, tracked); `config.local.json` (private values, deep-merged over `config.json`), `state.json` and `.lock` are local-only and gitignored. Each `<name>/` subdir should also pre-exist on a new machine (`mkdir -p`), or stow folds it into a symlink and runtime files land in the repo. The repo is public: never commit coordinates, addresses or other personal values — put them in `config.local.json`.

### Per-Machine Exclusions (`.stow-local-ignore`)

Read-only machines that don't need all tools (e.g. a Mac without mail tools) can drop a `.stow-local-ignore` file in `stow-managed/` to exclude paths from being stowed. Stow reads this file automatically and skips matching entries.

Example `stow-managed/.stow-local-ignore`:
```
^snap/neomutt
^\.mbsyncrc
^\.config/msmtp
```

This file is gitignored — each machine keeps its own version. It is never committed to the repo.

### Bootstrap Conflicts

Some tools create plain files before stow runs. Stow cannot replace a regular file with a symlink and will abort with a conflict error. Back them up before running stow on a new machine:

```bash
mv ~/.claude/settings.json ~/.claude/settings.json.bak   # Claude Code default: {"theme":"dark"}
mv ~/.pi/agent/settings.json ~/.pi/agent/settings.json.bak  # Pi default: {"lastChangelogVersion":"..."}
mv ~/.gemini/config/config.json ~/.gemini/config/config.json.bak  # Antigravity global config
mv ~/.gemini/antigravity-cli/settings.json ~/.gemini/antigravity-cli/settings.json.bak  # Antigravity CLI settings
```

Then stow will create the symlinks pointing to the repo versions.

**Pi guard directories** — `~/.pi/` and `~/.pi/agent/` are created by pi on first run, so they'll usually exist before stow runs. If setting up stow before ever running pi, pre-create them:

```bash
mkdir -p ~/.pi/agent ~/.pi/agent/extensions ~/.pi/agent/agents
```

### git-crypt (Encrypted Repos)

Some repos (e.g. `scribbles`, `health-analytics`) use **git-crypt in GPG mode** to encrypt sensitive files at rest. Each repo has the GPG public key committed inside `.git-crypt/`; unlocking requires the corresponding private key to be present on the machine.

**Convention: one personal GPG key, added to every encrypted repo.** All repos use the same GPG identity — `git-crypt add-gpg-user YOUR_EMAIL` — so the same private key unlocks everything.

**This repo encrypts `stow-managed/.claude/skills/dad/` and `stow-managed/.claude/skills/introspection/`** (rules in `.gitattributes`, key FAC6E7BA). After pulling, run `git-crypt unlock` here; on a machine without the key, add `^\.claude/skills/dad` and `^\.claude/skills/introspection` to `.stow-local-ignore`, or stow links ciphertext as broken skills. Never stage either directory without the `.gitattributes` rule in place — the file would land in public history as plaintext.

**Setting up on a new machine:**

```bash
# On the source machine: export the private key
gpg --export-secret-keys --armor YOUR_EMAIL > ~/private.key

# Transfer securely (scp, USB, etc.) — never email
# On the new machine:
gpg --import ~/private.key
rm ~/private.key

# Trust the key (required — git-crypt rejects untrusted keys)
gpg --edit-key YOUR_EMAIL
# gpg> trust → 5 (ultimate) → quit

# Unlock each repo
git-crypt unlock    # run from inside each encrypted repo; no key file argument needed
```

`git-crypt` must be installed (`sudo apt install git-crypt`). The `dotfiles-audit` script checks for it.

### Machine-Specific Claude Code Settings (`settings.local.json`)

`stow-managed/.claude/settings.json` stows to `~/.claude/settings.json`, which is **user-level scope** — it applies to all Claude Code projects on the machine, not just this repo. Do not confuse it with the project-level `.claude/settings.json` that would live in a project root.

Settings that vary per machine (e.g. the status bar command) belong in `~/.claude/settings.local.json`, which is never committed.

`settings.local.json` overrides `settings.json` at runtime. Common machine-specific overrides:
- `statusLine` — custom status bar (only relevant on machines with the script installed)
- Machine-specific permission rules

Example `~/.claude/settings.local.json`:
```json
{
  "statusLine": {
    "type": "command",
    "command": "bash $HOME/.claude/statusline-command.sh"
  }
}
```

## Machine Setup Audit (`dotfiles-audit`)

`stow-managed/bin/dotfiles-audit` is the deterministic, **read-only/non-destructive** source of
truth for whether a machine is correctly set up. It checks required binaries, opt-backed wrapper
health, guard directories, expected repos/paths, git submodule state, broken stow symlinks,
Docker, gws-cli config, optional/WIP mail tools, and version drift against `versions.lock`.

**Fresh agents should run it first** to assess machine state before diagnosing setup problems —
its output points at the failing check and a remediation hint for each.

```bash
dotfiles-audit                    # full check; exit 0 only if no FAILs (WARNs don't fail it)
dotfiles-audit --fails            # FAIL/WARN lines + Summary counts only — routing tier
dotfiles-audit --update-versions  # rewrite versions.lock from installed versions (primary only)
dotfiles-audit --no-color         # plain output (also honours NO_COLOR)
```

`dotfiles-diff` is the companion stow-drift inventory tool:

```bash
dotfiles-diff                  # full per-item LINKED/LOCAL/WRONG/BLOCKED/FOREIGN/MISSING listing
dotfiles-diff --summary        # anomaly lines only (WRONG/BLOCKED/FOREIGN/MISSING/BROKEN) + counts — routing tier
dotfiles-diff --no-color       # plain output (also honours NO_COLOR)
```

For agent routing decisions, prefer `dotfiles-audit --fails` and `dotfiles-diff --summary` — they suppress the 400+ LINKED/LOCAL/PASS lines that are noise at routing altitude and re-inflate context on every subsequent turn.

`versions.lock` is **this machine's committed snapshot** of tested tool versions, so drift can be
tracked across machines. Drift is directional: installed *behind* the lock is flagged `WARN …
BEHIND` (actionable); installed *ahead* of the lock is a dim `PASS … (ahead of lock=…, ok)` and
needs no action. Refresh the snapshot with `--update-versions` on a primary machine.

## What Must Never Be Committed

This repo is version-controlled and potentially synced across machines — **never commit sensitive or runtime-specific data.** Before staging any changes, verify that no file contains:

- **Credentials or secrets** — API keys, tokens, passwords, `.credentials.json`
- **Shell history** — `.zsh_history`, `.bash_history`
- **Runtime state** — session data, plans, todos, cache, debug output
- **Machine-specific private data** — anything that should stay in a `.local` file

If in doubt, use a `.local` file (untracked) rather than the shared config. The `.gitignore` should be kept up to date to prevent accidental commits of these file types.

## Tool Stack

- **Shell**: Zsh + Powerlevel10k
- **Terminal**: Alacritty
- **Multiplexer**: Tmux (tpm, tmux-resurrect, tmux2k)
- **Editor (primary)**: Neovim (Lua config, lazy.nvim)
- **Editor (secondary)**: Helix
- **Git diff**: delta
- **Fuzzy finder**: fzf + ripgrep
- **Cloud sync**: rclone (Google Drive)
- **Mail**: mbsync + msmtp + NeoMutt (WIP)
- **Agentic harnesses**: Claude Code, Antigravity, pi (`~/opt/pi/`)
- **Container runtime**: Docker (`/usr/bin/docker`) — used by on-demand agent skills (e.g. web-search/SearXNG)

## Docker-Backed Agent Skills

Some agent skills spin up a backing Docker service on demand (host networking, ~10–15s cold start on first pull). The `docker` skill auto-invokes before any `docker run` and covers both the persistent and per-call lifecycle patterns plus the host-networking rationale — follow it rather than duplicating the detail here.

Current Docker-backed skills:

| Skill | Pattern | Image | Container name | Config |
|---|---|---|---|---|
| `web-search` | persistent | `searxng/searxng` | `searxng-websearch` | `~/.config/searxng/settings.yml` |

If Docker is absent on a read-only or minimal machine, exclude the relevant agent script via `.stow-local-ignore`.

## Pi Documentation

Pi's full documentation lives at `~/opt/pi/docs/`. If any task involves pi configuration, settings, skills, extensions, or providers, read the relevant docs from there rather than relying on training data.

If `~/opt/pi/docs/` does not exist on this machine, alert the user before proceeding — pi may not be installed or may be at a different path.

**Target platforms**: Linux (primary) and macOS (read-only pull target). Scripts and shell commands must be portable — avoid GNU-specific flags (`readlink -f`, `realpath` without fallback, `stat -c`, etc.). Use `python3` as a fallback when a portable equivalent is not available.

## Key Conventions

- **Comma-prefix aliases** (`,upload_notes`, `,pdfcompress`, etc.) are used throughout `.zshrc` to namespace custom commands and avoid collisions with system commands
- **Git submodules** are used for external dependencies: `powerlevel10k`, `tpm`, `tmux-resurrect`, `tmux2k`
- **Non-stow directories** (`aider/`, `vscode/`, `darktable/`, `dockerfiles/`, `system/`) are managed manually and not symlinked. `system/` holds config installed into `/etc` via its own install script (see `system/README.md`).

## Design Goals to Keep In Mind

1. **Portability first** — config should work across all devices with minimal friction
2. **Generic vs local split** — don't pollute shared config with device-specific details; use `.local` files
3. **Uni-directional for read-only devices** — some devices are consumers only; design with this constraint in mind (don't rely on bidirectional merges)
4. **Minimal manual steps on pull** — the goal is for `git pull` + `stow` to be sufficient to get up to date on any device

## Documentation and Ideas Repository

Two top-level directories hold institutional knowledge discovered across sessions:

- **`docs/`** — *settled* conventions and best practices reached after research or experience. Treat as authoritative. Before any substantial change, check `docs/` for conventions that constrain implementation; if one turns out wrong, update it rather than working around it. Examples: `skill-authoring-best-practices-2026-06-17.md`, `git-commit-message-philosophy.md`.
- **`ideas/`** — *well-researched* proposals not yet implemented. Each documents context, problem, rationale, findings, and next steps — enough that another agent can resume it. Check `ideas/` before researching an improvement; when deferring a researched improvement, write an idea doc so the context isn't lost. Example: `install-svelte-skills.md`.

The dividing line: settled → `docs/`; still speculative → `ideas/`.

## Subdirectory & Reference Context

Detail has been pushed out of this root file to keep it lean; it loads on demand:

- **`stow-managed/bin/AGENTS.md`** — binary wrappers, agent-only scripts, script dependency management (PEP 723 / Node), and lint enforcement. Loads when editing files under `bin/`.
- **`stow-managed/.pi/agent/extensions/AGENTS.md`** — pi extension TUI conventions and hook instrumentation. Loads when editing pi extensions.
- **`docs/hook-analytics-reference.md`** — the unified hook logging/analytics system (JSONL schema, instrumentation steps, `hook-analytics` CLI).
- **`docs/tailscale-mullvad-routing-2026-06-25.md`** — settled writeup of the Tailscale+Mullvad CGNAT bypass (the two-mark mechanism); implementation lives in `system/`.
