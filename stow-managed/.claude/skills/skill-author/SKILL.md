---
name: skill-author
description: >-
  Create or update an agent skill (Agent Skills standard, works in Claude Code, pi and other harnesses) under stow-managed/.claude/skills/. Use when the user says "create a skill", "write a skill", "new skill called X", or "update skill X".
---

You are running the skill-author skill. Your job is to create or update a skill in this dotfiles repo.

`$ARGUMENTS` contains the skill name and any description the user provided. Parse it generously; degrade gracefully when arguments are absent.

## Conventions to follow

**Location:** `stow-managed/.claude/skills/<skill-name>/SKILL.md` for global skills shared across all projects.

For skills that reference a specific repo (paths, project conventions, domain knowledge tied to one codebase), place them in `<repo>/.claude/skills/<skill-name>/SKILL.md` instead — they load automatically in that project and don't pollute the global skill list. If it's unclear whether a skill is global or project-specific, ask the user.

**Pi bridge for project-local skills:** When creating a project-local skill, also ensure `<repo>/.pi/settings.json` exists with the skills bridge so pi can discover the skill too. Create it if missing:

```json
{
  "skills": ["../.claude/skills"]
}
```

This tells pi to load project-local Claude Code skills from `<repo>/.claude/skills/` (paths in `.pi/settings.json` resolve relative to `.pi/`, so `../` goes up to the repo root). If the file already exists, ensure the `"skills"` array includes `"../.claude/skills"` and add it if absent — don't overwrite other settings.

Skills are stowed (or placed directly) into `~/.claude/skills/` and picked up by Claude Code automatically. Supporting files (reference data, templates) live alongside `SKILL.md` in the same directory — reference them at runtime via `$CLAUDE_SKILL_DIR`:
```bash
cat "$CLAUDE_SKILL_DIR/references/pandas.md"
```

**Frontmatter.** Skills follow the open Agent Skills standard (agentskills.io), which pi, Claude Code, Codex, Cursor and others all read. Write the portable subset by default so a skill works in every harness this repo serves; add harness-specific fields only when you need them, since other harnesses ignore unknown fields silently.

```markdown
---
name: <skill-name>
description: >-
  <what it does + when to invoke + trigger phrases, 1024 characters or fewer>
---
```

Portable fields (the standard; pi documents exactly these):

| Field | Notes |
|---|---|
| `name` | Lowercase letters, digits, single hyphens; max 64 chars; match the directory name (some harnesses enforce it). Prefer a descriptive name; a gerund (`processing-pdfs`) is optional, but never `helper`/`utils`/`tools`. |
| `description` | **Max 1024 characters** (the standard's limit). A skill without one is not loaded by pi. |
| `disable-model-invocation` | `true` hides the skill from automatic selection (explicit `/skill-name` only). The default is `false`, so don't write the line otherwise. |
| `license`, `compatibility`, `metadata`, `allowed-tools` | Optional; `allowed-tools` is experimental. |

Claude Code only (pi and others ignore these without an error, so the skill still loads, minus the behaviour): `when_to_use` (extra trigger text appended to `description`; the two together are truncated at 1,536 characters in the listing), `user-invocable: false`, `disallowed-tools`, `argument-hint`/`arguments`, `model`, `effort`, `context: fork` with `agent:`, `paths`. Verify against the current docs (code.claude.com/docs/en/skills) before relying on one, since this list moves fast; field names must match exactly or they are ignored.

Don't depend on a Claude-Code-only field for correctness. If a skill needs `context: fork` to behave safely, say in the body what the fork was for, so another harness can still follow it.

Always use the `>-` block scalar for `description`. Descriptions almost always contain `Trigger phrases: "..."`, which puts a colon inside an unquoted YAML value; strict parsers (including pi's) reject that with "Nested mappings are not allowed in compact mappings". `>-` folds the value into a plain string and sidesteps the issue.

## Description essentials

The description is the *only* thing Claude reads to decide whether to invoke the skill — a weak one means the skill silently never fires. Structure it in three parts:

1. **What the skill does** — one clause, plain language: `"Apply Python best practices…"`
2. **When to auto-invoke** — explicit pre-condition with "Auto-invoke BEFORE…": `"Auto-invoke BEFORE writing or running any Python code, reading/editing any .py file…"`
3. **Trigger phrases** — a comma-separated list of exact words/phrases the user or context might contain: `"Trigger phrases: 'python', 'uv', '.py file', 'pip install'"`

Weak (passive, no pre-condition):
> Apply Python best practices. Trigger phrases: "python", "uv".

Strong (imperative, explicit pre-condition, observable triggers):
> Apply Python best practices — covers build toolchain and package management. Auto-invoke BEFORE writing or running any Python code, reading/editing any .py file, or executing any uv/pip/poetry command. Trigger phrases: "python", "pip install", "virtualenv", "pyproject.toml", ".py file", "uv", "poetry".

**Length budget:** 1024 characters is the hard portable cap (pi enforces it; Claude Code's own cap is 1536 for description plus `when_to_use`, truncating the tail). Put the key use case and the strongest triggers first, because the tail is what gets cut. Detail about *how* the skill behaves belongs in the body, not the description; the description only has to route.

For the deeper rules, the auto-invoke-vs-explicit distinction, and the 20-query trigger-accuracy test (the single highest-leverage improvement), load `references/description-and-triggers.md`.

## Authoring approach

The generic craft (concise bodies, degrees of freedom, references one level deep, checklists, feedback loops, anti-patterns) is settled in `docs/skill-authoring-best-practices-2026-06-17.md` at the dotfiles repo root; read it rather than re-deriving it. Steps below are the working method.

0. **Evaluate before you document.** Don't write a skill for a problem you imagine. Do the task once without it, notice what you keep explaining, then capture that. After drafting, test it with a fresh session that has only the skill (not the session that wrote it): watch where it misses a step, feed the specific miss back, and revise. Write the 20-query trigger test (see `references/description-and-triggers.md`) before polishing the body, since a skill that never fires is wasted effort.

1. **State the problem and why the skill exists** at the top of `SKILL.md` in 1–2 sentences — not just what commands it runs, but what failure mode or goal gives it its identity.
2. **Add Principles & Guardrails for evolving workflow/judgment skills** (e.g. planning, note-taking, tutoring, research): a compact 3–6 bullet block covering core values, explicit non-goals/boundaries, and what future edits must protect so the skill doesn't drift or bloat over time. Offload deeper philosophy, pitfalls, or modification litmus tests to `references/` via progressive disclosure. Skip this block for thin CLI/tool wrappers where the 1-sentence purpose is enough.
3. Write the prompt as a directive to an executing agent, not as documentation.
4. Use numbered steps for sequential flows; bullets for parallel work.
5. Explain *why* a rule exists rather than barking ALWAYS/NEVER — reasoning generalizes to cases the rule didn't anticipate, and the model follows it more reliably.
6. Match instruction specificity to task fragility — a fragile narrow-bridge step needs an exact command; an open-field decision needs only direction. See `references/instruction-design.md`.
7. Keep it lean — add detail only where ambiguity would cause real harm. Prefer concrete examples over abstract rules.
8. Be explicit about high-stakes don'ts (force-push, blanket staging, destructive deletes), with a clause of why.

## Scope — one skill or several

The open standard's test (agentskills.io/skill-creation/best-practices):

> "Skills scoped too narrowly force multiple skills to load for a single task,
> risking overhead and conflicting instructions. Skills scoped too broadly
> become hard to activate precisely."

Before creating a skill, check whether an existing one already covers that unit
of work; if so, extend it, usually with a reference file.

- **Fold together** when the skills routinely load for the same task, or one
  change means editing both. Make the smaller one a reference file, and state
  each shared rule once so the files can't disagree. Example: `planner` absorbed
  `task-management` as `references/tasks.md`.
- **Keep separate** when each is useful without the other, or when one
  description can't name both sets of triggers within 1024 characters. Example:
  `calendar-management` stays out of `planner`.
- **After folding**, point `SKILL.md` directly at the new file with an explicit
  load condition, `rg` for the old skill name and repoint every mention, and
  remove the old directory and its `~/.claude/skills/` symlink.

## Progressive disclosure — reference files

For skills covering multiple distinct sub-topics, keep `SKILL.md` lean and offload detail into a `references/` subdirectory. `SKILL.md` always loads; reference files are read on demand only when the relevant context is active. (This skill is itself an example — the body stays short, depth lives in `references/`.)

```
my-skill/
├── SKILL.md              # always loaded — core rules + conditional load instructions
└── references/
    ├── topic-a.md
    └── topic-b.md
```

In `SKILL.md`, add a load-on-demand section:
```markdown
## Load Reference Files When Relevant

Read these using the Bash tool (`cat "$CLAUDE_SKILL_DIR/references/<file>"`). Do not guess their contents — read them.

- **references/topic-a.md** — load when: <condition>
- **references/topic-b.md** — load when: <condition>
```

Rules:
- Use a `references/` directory — never flatten with a `ref-` filename prefix.
- Keep references one level deep — `SKILL.md → references/x.md`, never `x.md → y.md` (the agent reads with previews and misses nested content).
- Each reference file covers exactly one sub-topic.
- Load conditions are concrete and observable (tool name, file type, error keyword), not vague intent.

## What to produce

1. Create the directory if it doesn't exist.
2. Write `SKILL.md` with correct frontmatter and a focused prompt.
3. Show the user the final file content.
4. Run the **review checklist** below.
5. **Pi bridge for project-local skills**: if this is a project-local skill (not under `stow-managed/.claude/skills/`), create or update `<repo>/.pi/settings.json` with the skills bridge. See the [Pi bridge](#pi-bridge-for-project-local-skills) section above.
6. **Symlink the skill — mandatory for global skills, do not skip or defer to the user.** A skill that exists only in `stow-managed/` is invisible to Claude Code and pi until it is linked into `~/.claude/skills/`, so an unlinked skill silently never loads. Run from the dotfiles repo root (stow resolves paths relative to cwd, and the shell may have reset elsewhere): `cd ~/Repos/dotfiles && ls -la ~/.claude/skills/<skill-name>`. If the link is missing, preview with `stow -v --simulate -t ~ stow-managed`, confirm it only links the new skill, then apply with `stow -v -t ~ stow-managed`. Re-run `ls -la ~/.claude/skills/<skill-name>` to confirm it resolves and `SKILL.md` is readable through it. Report what was linked. Tell the user a new session is needed to see it. Applies to updates too if the skill was never linked. Project-scoped skills need no stow step.
7. Remind them to `git add` and commit when ready — do not commit automatically.

## Review checklist (run before declaring done)

- [ ] Description has all three parts: what + when + trigger phrases (and uses `>-`), and is 1024 characters or fewer (check: `python3 -c 'import re,sys; m=re.search(r"description: >-\n((?:  .*\n)+)",open(sys.argv[1]).read()); print(len(" ".join(l.strip() for l in m.group(1).splitlines())))' <skill>/SKILL.md`); key triggers come first.
- [ ] Frontmatter uses only portable fields unless a harness-specific one is genuinely needed, and no default-valued fields (`disable-model-invocation: false`).
- [ ] Top of `SKILL.md` states the problem it solves and why it exists; for opinionated/evolving workflow skills, compact principles & non-goals are included to guide future edits (with deeper rationale in `references/` if needed).
- [ ] A fresh-session test was run, not just a read-through.
- [ ] Instructions are reasoned, not rigid — `why` given instead of bare ALWAYS/NEVER.
- [ ] Degrees of freedom fit the task — exact steps where fragile, direction where open.
- [ ] Scope is one coherent unit of work: it doesn't need another skill loaded for its normal tasks, and its triggers fit one description.
- [ ] Consistent terminology throughout; skill name is descriptive, not `helper`/`utils`/`tools`.
- [ ] If multi-topic: detail extracted to `references/`, one level deep, one sub-topic per file.
- [ ] If it ships scripts or spawns subagents: `references/quality-scripts-subagents.md` rules applied (declared deps, no voodoo constants, inlined subagent context).
- [ ] If it drives a noisy CLI or API: wrapper scripts exist for the common read paths so agents don't re-derive parsing each session (token-efficiency wrapper pattern — see `references/quality-scripts-subagents.md`). Skill-specific scripts live in the skill directory alongside `SKILL.md`; scripts shared across multiple skills go in `~/bin/agent_scripts/`.
- [ ] If it runs a script requiring root: a narrowly-scoped `NOPASSWD` sudoers rule is set up per `references/privileged-scripts.md`, not a blanket grant, and it's been verified with `sudo -n` (not plain `sudo`).
- [ ] Symlink created and verified via `ls -la ~/.claude/skills/<skill-name>` (global skills only) — this is not optional; don't declare done without it.
- [ ] For project-local skills: `.pi/settings.json` created/updated with `"../.claude/skills"` bridge.

## Load Reference Files When Relevant

Read these using the Bash tool (`cat "$CLAUDE_SKILL_DIR/references/<file>"`). Do not guess their contents — read them.

- **references/description-and-triggers.md** — load when: writing or revising a skill's `description` or trigger phrases, choosing auto-invoke vs explicit-only, or testing trigger accuracy.
- **references/instruction-design.md** — load when: writing the SKILL.md body, deciding how rigid an instruction should be, setting degrees of freedom, or naming the skill.
- **references/quality-scripts-subagents.md** — load when: the skill ships scripts, spawns subagents, or needs workflow checklists, validator feedback loops, or output-format templates.
- **references/language-skills.md** — load when: the skill being authored covers a programming language, framework, library, or technology stack (e.g. Python, TypeScript, Svelte, React, Go).
- **references/privileged-scripts.md** — load when: a skill needs to run a script or command as root/sudo without an interactive password prompt, or is failing to reproduce a previously-working `sudo -n` invocation.
