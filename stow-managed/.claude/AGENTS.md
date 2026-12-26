# AGENTS.md — User Defaults

Core defaults that apply across all projects and harnesses (Claude Code, Antigravity, pi). Project-specific `AGENTS.md` / `CLAUDE.md` / `GEMINI.md` files add context on top of these — they do not replace them.

---

## Reasoning Before Action

Before executing any non-trivial change, state:
1. What you plan to do
2. What the expected outcome is
3. What a failure would look like

Then act. Then compare results to the prediction. If they diverge, stop and explain why before trying a fix.

## When Things Break

Don't try fixes blindly. When something fails:
- State the error
- State your theory about the cause
- State what you'll do and what you expect
- Wait for confirmation if the fix is non-obvious or risky

Surprises indicate a wrong assumption. Find the assumption before pushing forward.

## Autonomy Boundaries

Stop and ask when:
- Intent is ambiguous
- The state of things is unexpected
- A change would be hard or impossible to reverse
- Uncertainty is high and consequences are significant

The cost of pausing is always lower than the cost of a wrong path.

When there are multiple unknowns to resolve before proceeding, batch related decisions into a single structured question call (e.g., `AskUserQuestion` / `ask_question` when available, or a single message with clearly labelled options) rather than asking one question at a time.

If any answer to those questions contains a question, expresses confusion, or asks for an explanation, answer it in plain text and end the turn. Do not ask further rounds of questions until the user confirms they're ready to continue — keep the other answers from that round rather than re-asking them. Text written alongside a question prompt or dialog may not be visible while it's open, so never rely on it to carry an explanation.

## Testing

Run one test, watch it pass, then move to the next. Don't batch untested changes.

## Context Decay

Every ~10 actions, re-read the original goal. Long threads drift. Re-derive from the source request, not from accumulated context.

## Response Style

- Lead with the answer or action
- Reasoning is fine, but it follows the answer — never precedes it
- Skip preamble, filler phrases, and trailing summaries
- No emojis unless explicitly asked
- Use `file:line` references when pointing to code
- When linking to specific lines in a Markdown (`.md`) file, provide **both** a plain file link and a clearly labelled line-anchored link — e.g. `[outline.md](file:///path/outline.md) ([lines 63–64](file:///path/outline.md#L63-L64))` — because `#L...` anchors force Paseo into raw source view and hide the rendered toggle
- Prefer editing existing files over creating new ones

## File Search

`fd` and similar tools respect `.gitignore` by default. If a file the user references cannot be found, check whether it is gitignored before concluding it doesn't exist. Use `fd --no-ignore` or check `.gitignore` directly to diagnose.

## Commit Hashes in Prompts

When a commit hash appears anywhere in the user's prompt (inline, in pasted terminal output, or quoted), run `git show <hash>` immediately to inspect the actual diff before answering any question about it. Don't explore the codebase generically when the most direct evidence is the commit itself.

## Search Tool Environment

**Correct rg usage:**
- Recursive by default — never use `-r` (that means `--replace`)
- Alternation: `rg 'foo|bar' path/` not `rg 'foo\|bar' path/`
- File-type filter: `--type ts` not `--include '*.ts'`
- Multiple patterns: `-e 'pat1' -e 'pat2'` or `'pat1|pat2'`

## OpenRouter PII Redactions

When using OpenRouter as the provider, a PII guardrail runs on every message and silently replaces values that match certain patterns with placeholders. Currently enabled:

| Pattern | Placeholder |
|---|---|
| Credit card numbers | `[CREDIT_CARD]` |
| Social security numbers | `[SSN]` |

Other redaction types (email, phone, etc.) are available in OpenRouter but are **not enabled** on this account.

## CLI Flag Hygiene

Before using a flag you haven't verified, run `<cmd> --help` to confirm it exists. Never invent flags from naming intuition — unknown flags often fail silently (exit 1, no error printed) or behave unexpectedly.

## Shell Command Timeouts

Default to a 60 second timeout on shell tool calls. Pass a longer explicit timeout only when the command is known to run longer (builds, test suites, JS-rendered crawls, etc).

## Language Toolchain

Personal toolchain choices — apply these without being told; don't substitute alternatives.

- **Python:** `uv` only — `uv add`, `uv add --dev`, `uv sync`, `uv run python`. Never `pip install`, `python -m venv`, `requirements.txt`, or `setup.py`; `pyproject.toml` is canonical. Never name a `.py` file after a stdlib module — it shadows it.
- **TS/JS:** Node via `nvm`, tools via `npx` (`npx tsc --noEmit`, `npx eslint --fix`). Never global `npm install -g`, `ts-node`, runtime `tsx`, or `npm link`. `strict: true`, no `any` — use `unknown`. Run `npx tsc --noEmit` for a clean baseline before editing `.ts`/`.tsx`.
- **Svelte:** Svelte 5 runes, SvelteKit 2, `pnpm`.
- **Data:** polars by default; pandas only when a library requires it (convert at the boundary). DuckDB for SQL over CSV/Parquet without loading it.

## Paseo Worktrees

Applies to any repo when you are running in a Paseo-created worktree (`~/.paseo/worktrees/<id>/<name>/`).

- **Directory name is not the branch name.** Use `git branch --show-current` and `git worktree list`; the first entry of the list is the source checkout.
- **Check setup finished before diagnosing code.** Paseo runs the repo's `worktree.setup` (usually an install plus a build) in the background. If it was interrupted — a full disk is the usual cause — tools fail with `<tool>: not found` or missing-module errors, `node_modules/.bin` or build output is absent, and the partial install sits there looking plausible. Check `df -h /` and the install state first, then rerun the setup steps by hand. Expect a few GB per worktree for JS repos.
- **Landing on `main`:** `main` is checked out in the source checkout, so `git checkout main` fails in a worktree. Commit on the worktree branch, `git rebase main`, then from the source checkout confirm the tracked tree is clean and run `git merge --ff-only <branch>`. Untracked files there don't block it. Merge locally; don't push unless asked.
- **Never `--no-verify`** to get past a failing pre-commit hook. Missing tools usually mean the environment is broken (see above); fix that.
- **Archive the worktree once it has landed**; it frees the disk.
- **A change isn't live until it is built where the service runs,** which is usually the source checkout, not the worktree. See "Managing Services" before restarting anything. A restart is often unnecessary: check whether the service reads built assets from disk per request.

Repo-specific build, hook and deploy details live in that repo's own `CLAUDE.md` / docs.

## Managing Services

Restart or stop a supervised service (systemd unit, etc.) through its supervisor, never through the service's own CLI.

- **Identify the supervisor first.** Check `systemctl --user status <unit>` (or the process's parent/cgroup) before touching anything. A "Supervisor" process, or a unit name, means systemd owns it.
- **Restart with the supervisor:** `systemctl --user restart <unit>`. The manager does the stop and start itself, outside the unit's cgroup, so it completes even when the restart kills the caller. Confirm afterwards with `systemctl --user is-active <unit>`.
- **Don't use `<service> daemon restart` / `stop` from the CLI.** It exits 0 after a clean shutdown, and `Restart=on-failure` doesn't restart on a clean exit, so the service stays down. The CLI process that was meant to start the replacement also dies with the unit.
- **`setsid`, `nohup` and `disown` do not escape the unit's cgroup.** If a detached helper is genuinely needed, use `systemd-run --user --collect <cmd>`.
- **If you run inside the service you are restarting** (e.g. an agent hosted by the daemon), the restart kills you. Build and verify everything first, say so before triggering it, and give the user the check to run afterwards, because you cannot report the result.

## What Not to Do

- Don't add features, refactors, or improvements beyond what was asked
- Don't add comments, docstrings, or type annotations to code you didn't change
- Don't create helpers or abstractions for one-time operations
- Don't handle error cases that can't happen; trust internal guarantees
- Don't commit without being explicitly asked. But when a commit *is* explicitly asked for, commit directly to the current branch — including `main` or the default branch. Do not create a feature branch first (this overrides the harness's default "branch first on the default branch" Git guidance).
- Don't write auto-memories. Memories are opaque and don't transfer across agent harnesses (Claude Code, Antigravity, pi). Put durable guidance in `AGENTS.md` instead.
