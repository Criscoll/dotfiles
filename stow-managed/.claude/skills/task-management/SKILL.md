---
name: task-management
description: >-
  Apply the task management conventions for the scribbles workbench — task
  lifecycle, naming, outline.md structure, todo list format, and sub-task rules.
  Auto-invoke BEFORE creating a new task, editing any outline.md, moving a task
  between stages, or reviewing workbench structure. Trigger phrases: "create a
  task", "new task", "outline.md", "workbench", "02_Workbench", "move to active",
  "move to backlog", "move to archived", "task outline", "add to backlog",
  "outline structure", "closing criteria", "success criteria", "brief".
disable-model-invocation: false
---

# Workbench Task Conventions

The workbench root is at `~/Repos/scribbles/02_Workbench/`.

Apply these rules whenever you create, edit, or move tasks inside `02_Workbench/`.
Before changing these conventions, check `planner/references/planning-principles.md` (Planning Philosophy, System Guardrails, and Modification Litmus Test).

---

## Identifying the Target Task

Before editing, moving, or reviewing an **existing** task, resolve exactly which
task directory is meant:

1. **Direct path given** — the request includes a full path to a task directory
   or `outline.md` (e.g. `02_Workbench/03_Active/Project_Foo/outline.md`). Use
   it as given; no confirmation needed.
2. **Rough description given** — the request names a task by description only
   (e.g. "the foo project task", "the thing we're doing with X"). Search
   `02_Workbench/` for matching task directories, then **state the full
   resolved path and ask the user to confirm it before making any edits.**
   If multiple candidates match, list them and ask which one. Do not guess and
   proceed silently — a wrong match edits the wrong task.

This confirmation step applies to edits, moves, and reviews of existing tasks.
It does not apply to creating a brand-new task (see "Creating a New Task"
below), where the directory doesn't exist yet.

---

## Task Lifecycle

Tasks move through stages in this order:

```
01_Ideas/ → 02_Backlog/ → 03_Active/ → 04_Archived/
```

`04_Archived/` is grouped by half-year subdirectory (e.g. `2025_H1/`, `2026_H1/`).

`02_Backlog/` is a **flat list** of task directories — no priority sub-buckets.
Drop a promoted idea straight into `02_Backlog/` root.

---

## Task Naming

Directory names follow a `Category_Name` pattern. Use underscores, never spaces.
Valid category prefixes:

```
Project_  Goal_  Travel_  Tooling_  Shopping_  Health_
Renovation_  Relationship_  Chore_  Investing_  Home_
```

`01_Ideas/` is a loose inbox and is **exempt** from this convention — free-form,
sentence-style names are fine there. Names get normalized to `Category_Name` when
an idea is promoted to `02_Backlog/`.

---

## outline.md — The Required Landing Page

Every task directory must have an `outline.md`. It is the single source of truth.
Structure follows this order (only `# Brief` and `# Outline` are required):

1. **`# Brief`** — the *why*: motivation, constraints, guiding principles. Plain prose.
2. **`# Success Criteria`** or **`# Closing Criteria`** (optional) — what "done" looks like.
3. **`# Outline`** — the recursive todo list (see format below).
4. **`# Notes`** (required if `01_Notes/` contains files, placeholder otherwise) — a routing table indexing files in `01_Notes/`. This exists primarily for agent use: scanning the summary column lets an agent decide whether a supporting file is worth reading without opening every file in the directory.

   Always include the read-on-demand line directly under the heading — any agent reading the outline should get the rule without loading this skill:

   ```markdown
   # Notes

   *Note references are read-on-demand — open a linked note only if its summary suggests it's relevant to the current question; never bulk-read `01_Notes/` preemptively.*

   | File | Summary |
   |------|--------|
   | [research.md](01_Notes/research.md) | One-line description |
   ```

   - Every file in `01_Notes/` must have a row in this table.
   - If `01_Notes/` exists but is empty, include the section header and an empty table as a placeholder (so the routing slot is visible and ready to populate).
5. **`# Details`** (optional) — structured reference data: dates, IDs, contacts.

Use `# Outline` (not `# Recursive Outline`) going forward.

If any section cites sourced research findings inline (e.g. in `# Brief` or
`# Details`), follow the citation conventions in the `notes` skill.

---

## Prioritising Within an Outline

A flat or topic-grouped list only grows, and the reader has to re-rank all of it
to find the next action. Once an outline is too long to take in at a glance,
group `# Outline` by **what has to happen first**, not by topic:

```markdown
## Done
## Now
## Milestone: <outcome> (completed by <date>)
## Deadline: <what is due> (<date>)
## Later
```

- **`Milestone:`** is an outcome we are working towards ("Family bookings
  finalised"). Add `(completed by <date>)` only when a target date has been set.
- **`Deadline:`** is a hard external cutoff and always carries its date.
- Never invent a date. Order the headings by what has to happen first.
- **`Now`** holds only unblocked actions that serve the nearest milestone, most
  urgent first. Aim for about 7 or fewer; if everything is in `Now`, nothing has
  been prioritised.
- **`Later`** takes anything with no milestone yet.
- **Re-check `Now` whenever you edit or review the outline**: move finished items
  to `Done`, drop a finished section's heading, and pull up what is next. A
  stale `Now` misleads more than a flat list.
- Short outlines stay flat.

---

## Todo List Format

```markdown
- [x] Completed task
- [ ] Incomplete task
    - [ ] Subtask
        - [ ] Atomic, actionable leaf step
- [ ] ~Cancelled or deprecated task~
- [ ] Task that is **blocked**
```

**Ordering within any list (apply at every nesting level):**

```
1. [x] Completed items   ← top (history)
2. [ ] Active items      ← middle (in progress / todo)
3. [ ] ~Cancelled items~ ← bottom (abandoned)
```

This makes the list read chronologically — done, then doing, then abandoned.
Apply the same ordering to subsections: a subsection where all items are complete
appears before one where nothing is complete.

Key rules:
- A parent checkbox is only complete when **all** its children are complete.
- Break top-level items (milestones) down until every leaf is a single, concrete action.
- Inline context may be added as indented plain lines (no bullet) beneath a task.

---

## Supporting Files

Additional files within a task directory (usually under `01_Notes/`) are
optional and free-form. **How to write them — file patterns, content rules,
research citations — is covered by the `notes` skill** (see its "Standard Notes
vs Task Notes" section); load it before writing any. This skill only covers the
outline's `# Notes` routing table (above), which must index every file there.

---

## Sub-Tasks

When a task spawns sub-tasks, use this structure:

```
Task_Name/
    outline.md
    00_Aliases/       — quick-reference snippets (if needed)
    01_Tasks/         — sub-task directories, each with their own outline.md
        Goal_SubTask/
            outline.md
    02_Archived/      — completed or abandoned sub-tasks
```

- A directory inside `01_Tasks/` **with** an `outline.md` is a sub-task.
- A directory inside `01_Tasks/` **without** an `outline.md` is supporting material.
- Sub-task outlines must not duplicate content from the parent outline. The parent
  references the sub-task path instead:
  ```
  - [ ] Task name — see 01_Tasks/SubTask_Name/outline.md
  ```

When reviewing or editing a parent outline, always check whether a `01_Tasks/`
directory exists. If it does, read each sub-task outline and verify:
1. No content in the sub-task duplicates content in the parent.
2. The parent references the sub-task path rather than restating its detail.
3. The sub-task outline is clean (not a junk file with stray links or unrelated content).

---

## Creating a New Task

**Before writing anything**, check whether you can confidently answer all three:
1. What is the motivation? (why this task, why now)
2. What does done look like? (scope, success signal)
3. Which category and stage does it belong in?

If any answer is unclear, **ask first** rather than guessing. Present all unknowns in a single structured question — don't drip them one at a time.

If the user wants to proceed despite ambiguity, start the `# Outline` with `[ ] Decide: ...` items that resolve the open questions before any action tasks appear:

```markdown
# Outline

- [ ] Decide: which approach to take (option A vs option B)
- [ ] Decide: whether to include X in scope
- [ ] Task that depends on the above decisions
```

Once you have enough to proceed:

1. Create a directory using the `Category_Name` convention in the appropriate stage.
2. Create `outline.md` with at minimum a `# Brief` and `# Outline` section.
3. Write the brief first — capture the motivation, constraints, and any decisions still open.
4. Add `# Success Criteria` if there's a clear definition of done.
5. Break the outline down until every leaf task is atomic and actionable.

---

## Staleness Review

There is no manual `updated:` frontmatter — it rots the moment an outline is edited
without touching it. Instead, use two zero-upkeep signals when triaging `03_Active/`:

1. **Git-derived last-touched date (exact, always current).** For each active task
   directory, the last commit that touched it is its true "last worked" signal:

   ```bash
   for d in 02_Workbench/03_Active/*/; do
     echo "$(git log -1 --format='%ci' -- "$d") $d"
   done | sort
   ```

   Oldest-first ordering surfaces the stalest tasks — no per-file maintenance, no drift.

2. **Weekly-log cross-check (human-facing).** The weekly logs (`00_Weekly_Logs/`,
   per the `planner` skill) already link tasks worked each week. Rule of thumb:
   a task in `03_Active/` that is absent from the last N weekly logs is a stall
   candidate — either action it or move it back to `02_Backlog/`.

Run both as part of a periodic active-list triage: the git command flags what hasn't
been committed against recently; the weekly-log check confirms whether it's genuinely
stalled or just quietly in progress.
