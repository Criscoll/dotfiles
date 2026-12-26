---
name: planner
description: >-
  Manage planning and tasks in the scribbles workbench (02_Workbench): weekly
  logs, Today and Weekly Goals, capture.md, and task directories with their
  outline.md (creation, naming, structure, lifecycle). Auto-invoke BEFORE
  creating a task, editing any outline.md, moving a task between stages,
  creating or editing a week log, deciding what to focus on today or this week,
  adding or ticking goals, reviewing overwhelm or stalled goals, rolling over a
  day or week, or triaging capture.md. Modes: `/planner check` (full sweep) and
  `/planner overlap` (overlap audit). Trigger phrases: "create a task", "new
  task", "outline.md", "workbench", "add to backlog", "move to active", "move to
  archived", "task outline", "success criteria", "planner", "weekly log",
  "capture.md", "weekly goals", "log today", "what should I focus on", "state of
  play", "feeling overwhelmed", "get on top of things", "roll over", "carry
  forward", "waiting for", "reconcile goals", "overlap audit".
---

# Planner — Weekly Logs, Tasks, and Outline Reconciliation

Life is chaotic and willpower alone doesn't scale. Without systems and rituals,
two things break: you get ambushed by avoidable deadlines and overwhelm, or you
stay busy on ad-hoc demands while drifting away from the fundamentals and
long-term progress that actually elevate your life.

This skill exists to keep you grounded in the right direction day-to-day and
week-to-week — running execution through lightweight systems rather than
short-term reaction, surfacing lead times and blockers early, protecting daily
fundamentals, and steadily moving the needle across life's facets.

The weekly log (`~/Repos/scribbles/02_Workbench/00_Weekly_Logs/`) is the single
source of truth for `# Today` and `# Weekly Goals`. Task `outline.md` files
(`02_Workbench/01_Ideas/` → `04_Archived/`) hold project detail and steps. This
skill owns both, so each rule lives in one file and the rest point to it.

---

## Load Reference Files When Relevant

Read these with `cat "$CLAUDE_SKILL_DIR/references/<file>"` (or
`~/.claude/skills/planner/references/<file>`). Do not guess their contents.

- **references/tasks.md** — load BEFORE creating, editing, moving or reviewing
  any task directory or `outline.md`, and for `check` / `overlap`. The rules
  aren't repeated here, so skipping it means guessing them.
- **references/weekly-log.md** — load BEFORE writing to a week log or
  `capture.md`, wording a goal, success line or Today entry, and for any
  rollover, `check` or `overlap`.
- **references/weekly-rollover.md** — load when: `week: EXPIRED` or `NO_LOGS`,
  creating a new week file, migrating incomplete goals, checking task links, or
  triaging `capture.md`.
- **references/today-rollover.md** — load when: `today_section: STALE` or
  `MISSING`, starting a new day's focus, or folding a finished day into
  `# Progress`.
- **references/askuserquestion-population.md** — load when: choosing a week's
  goals, fixing success lines, populating `# Today`, or whenever you'd otherwise
  ask the user to freehand list items.
- **references/reconcile.md** — load at `check` step 3.
- **references/cross-task.md** — load at `check` step 4, during week rollover
  inside `check`, or for `overlap`.
- **references/planning-principles.md** — load when: modifying or auditing
  `planner` or `calendar-management`; a goal has carried 2+ weeks or the user is
  stuck/overwhelmed; or the user asks for planning advice or a system review.
  Never load for routine ticks or simple Today edits.

---

## Trust Rules, Marks & Boundaries

- **Log is source of truth for weekly goals.** Goals enter only via rollover,
  mid-week additions, or `capture.md` triage.
- **Completions propagate; content changes are asked.** A completion on either
  side proposes ticking the matching item on the other. Adding, removing,
  rewording, or rescoping is always a question.
- **Granularity guard.** A log success line is an outcome; outline items are
  steps. A ticked line proposes ticking only outline steps it fully covers. If
  an open step sits under it, report a conflict and ask whether the log tick is
  premature or the outline is stale — don't tick either side.
- **Equivalent wording is not a discrepancy.** Only differences in meaning or
  scope count. Never reword for style.
- **Nothing is written without confirmation.** The exception is task work the
  user asked for directly, which follows the confirmation rules in
  `references/tasks.md`.

| Meaning | Log | Outline |
|---|---|---|
| done | `[x]` (read `[X]` as done; write `[x]`, don't mass-normalise old ones) | `[x]` |
| cancelled / deprioritised | `~struck~` | `~struck~` |
| open | `[ ]` | `[ ]` |

**List rules (logs and outlines, at every nesting level):**
- Order items done, then open, then cancelled, so a list reads chronologically.
- A parent is ticked only when every child that isn't cancelled is ticked.

**Boundaries:**
- No git in `~/Repos/scribbles` (no fetch, pull, or commit).
- Past week logs are historical snapshots — never edit them except during the
  expiring week's close-out (including reflection lines).
- Write reflection lines only at weekly rollover; mid-week answers are guesses.

---

## Planning Philosophy & System Guardrails

Check proposed plans and any future edits to `planner` or
`calendar-management` against these. For pitfalls, coaching nudges, and the
full modification litmus test, load `references/planning-principles.md`.

**Planning Philosophy (how we plan)**
- **Systems & rituals over willpower** — habits and routines compound over
  years; ad-hoc decisions create stress and drift. When something keeps
  slipping, fix the system or ritual rather than trying harder with willpower.
- **Protect fundamentals & continuous progress** — clearing reactive admin
  isn't progress. Protect daily foundations (sleep, exercise, diet, sustainable
  work/balance, shared life) and keep genuine forward motion on facets that
  elevate life long-term.
- **Front-load lead times & external blockers** — spot third-party
  dependencies, waiting periods, and lead times early and trigger them *first*,
  before timelines compress into stressful surprises.
- **Cap WIP & prioritise leverage** — ~3–5 active tracks max, 1–3 meaningful
  outcomes in `# Today`; protect the 1–2 items that make the week a win even if
  everything else slips.
- **Zoom to the horizon** — Today = start-without-thinking actions; This week =
  concrete outcomes; 2–4 weeks = `[DEADLINE]` / `[START]` triggers only;
  >1 month = milestones in outlines.
- **Size by past output, leave buffer** — counter the planning fallacy using
  recent weeks' actual throughput; plan to ~70–80% of real remaining space.
- **Design for low-capacity weeks** — degrade gracefully with zero catch-up
  tax; scale `# Today` to real energy, never an idealised template.
- **Separate deciding from doing (cue hard tasks)** — define the exact first
  action during planning; for goals carried 2+ weeks or avoided, attach a
  concrete when/where trigger.
- **Plans are hypotheses, not contracts** — expect deviation; use short weekly
  reviews to expose stalls (`carried Nx`), drop stale items, and adjust.

**System Guardrails (how the tooling stays maintainable)**
- **Clear layer boundaries (zero sync tax)** — Calendar (`calendar-management`:
  sacred territory — fixed commitments, `[DEADLINE]`s, `[START]`/`[CHECK]`
  triggers), Weekly Log (`00_Weekly_Logs/`: this week & today), Outlines
  (`02_Workbench/`: project brief, steps, lifecycle), Inbox (`capture.md`:
  batched at weekly rollover). Never duplicate state across layers.
- **Zero-upkeep over manual hygiene** — derive signals (`git log`,
  `carried Nx`) rather than adding metadata fields that rot.
- **Outcomes over activity** — every goal and Today item passes the concrete
  outcome test; ban vague verbs and fake-productivity reflections.
- **No silent drift & recognition over recall** — never silently carry or drop
  unfinished items; drive choices via `AskUserQuestion` candidates.
- **Minimum viable system (anti-bloat test)** — only add a rule/section to fix
  an observed breakdown, with zero duplicate state, zero manual upkeep, and
  less ritual cost than the cognitive load it saves. Subtract before adding.

---

## Modes & Setup

When invoked explicitly (`/planner <args>`), read `$ARGUMENTS`:
- **(empty)**: ask what the user needs before running anything.
- **`check`**: full sweep (rollover gate, read all active outlines, reconcile
  log and outlines, implication sweep, overlap audit on week rollover, confirm
  and apply). Runs only when asked by name.
- **`overlap`**: cross-task overlap audit on its own.
- **Task work (or auto-invoked for it)**: create, edit, move or review a task or
  its `outline.md`. Follow the Task Work workflow; skip Setup.
- **Anything else (or auto-invoked)**: a targeted request — tick a goal, add a
  Today item, roll over a stale day/week, triage `capture.md`, or answer a
  question about this week's goals. Read only what that job needs.

`check` and `overlap` are modes only when the arguments are nothing but those
words, in any order or case. If unclear, ask.

### Setup (Melbourne time, always)

Never guess the date or use `date.today()` / shell `date`: the box runs on UTC
while the user is in Melbourne (`Australia/Melbourne`), so Monday morning until
~10–11am UTC still says Sunday and would pick the wrong week and Today date.

1. Run the read-only local snapshot script to get exact Melbourne dates, log
   status, focus log, active outline paths, and backlog names:
   ```bash
   ~/.claude/skills/planner/scripts/snapshot
   ```
2. State the Melbourne date you're treating as "today" (the `today:` line).
3. Load the reference files whose conditions (above) this run meets.

### Reading the snapshot

- **`focus_file`**: the current week's log, or the latest older log if the week
  has expired. A log created early for a later week (`ahead:`) is never the
  focus.
- **`week:`**: `CURRENT`, `EXPIRED (latest …, current …)`, or `NO_LOGS`.
- **`today_section:`**: `CURRENT`, `STALE (…)`, `MISSING`, `AHEAD (…)` (written
  in advance — leave it alone), or `UNRESOLVED (…)` (malformed — report and
  ask).

---

## Workflows

### Task Work

1. Read `references/tasks.md` before touching anything; it holds the target
   confirmation, naming, structure and creation rules.
2. Do the job. Don't run a rollover or read the weekly log unless the request
   involves this week's goals. Run `snapshot` only if you need today's date.

### Targeted Request (default)

1. **Setup** (snapshot + state Melbourne today).
2. **Rollover check.** If `week: EXPIRED`/`NO_LOGS` or `today_section:
   STALE`/`MISSING`, say so in one line. Run rollover (`references/weekly-rollover.md`
   or `references/today-rollover.md`) when the user asks, or before writing to an
   out-of-date log.
3. **Do the job**, touching only named items. Propagate completions to matching
   items on the other side (log ↔ linked outline) subject to the trust rules.
4. **Finding a task.** Match against the snapshot's active outline paths and
   backlog names first; if needed, `rg -l` key terms across `03_Active/` and
   `02_Backlog/`, and open only the top 1–3 candidates' Briefs. Never bulk-read
   all outlines on a lookup.
5. **Confirm and apply** (same as `check` steps 6–8). Never run implication
   sweep, overlap audit, or whole-week reconcile on a targeted request — if you
   spot wider drift, mention it in one line and suggest `/planner check`.

### Full Sweep (`check`)

Run Setup in full, and read `references/tasks.md` and
`references/weekly-log.md`.

1. **Rollover gate.** If `week: EXPIRED`/`NO_LOGS`, run
   `references/weekly-rollover.md` (which includes the overlap audit before
   picking new goals). If `today_section: STALE`/`MISSING` in the current week,
   run `references/today-rollover.md`. Re-run `snapshot` after each branch.
2. **Read every active outline** in full (`TASKS: active outlines`). Respect
   each outline's `# Notes` read-on-demand rule — never bulk-read `01_Notes/`.
3. **Reconcile** log and outlines using `references/reconcile.md`.
4. **Cross-task.** Run the implication sweep (`references/cross-task.md`). Also
   run the overlap audit if `overlap` was passed (week rollover already runs it
   in step 1).
5. **Report.** Numbered list grouped by discrepancy kind, naming sides, proposed
   fix, and direction (`outline → log`).
6. **Confirm.** Batched `AskUserQuestion` rounds (up to 4 questions/call), with
   proposed fix first as `(Recommended)`.
7. **Apply** confirmed changes only: outlines first, then log and `capture.md`.
8. **Close.** One line per side (log/`capture.md`, outlines) stating what
   changed and anything deferred.

### Overlap Audit (`overlap`)

1. Run Setup and read `references/tasks.md` and `references/weekly-log.md`.
2. Read every active outline in full (respecting `# Notes` read-on-demand).
3. Run the overlap audit in `references/cross-task.md`, then confirm, apply, and
   close as in `check` steps 6–8.
