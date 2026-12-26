---
name: calendar-management
description: >-
  Apply calendar conventions — sacred-territory scheduling (fixed commitments,
  [DEADLINE] hard dates, and [START] tickler triggers only; no flexible to-dos),
  tick/cross completion marks, note prefixes, and legacy triage rules. The
  02_Goals calendar (Move the Needle and Goals for the Week) is retired; daily
  and weekly goals live only in the scribbles weekly log. Auto-invoke BEFORE
  creating, updating, or reviewing any calendar event, or triaging past-due
  events. Trigger phrases: "calendar", "tick", "cross", "✅", "❌", "carry
  forward", "event", "calendar-update", "calendar-create", "calendar-list",
  "mark complete", "update event", "completed task", "due date", "missed",
  "overdue", "pending task", "reschedule event", "move event", "deadline
  trigger", "tickler".
---

# Calendar Management Conventions

This skill implements the established calendar-triage conventions. All operations go through the wrapper scripts in `~/bin/agent_scripts/`. Direct `gws-cli` calls are blocked by the guard hook. Before changing these conventions, check `planner/references/planning-principles.md` (Planning Philosophy, System Guardrails, and Modification Litmus Test).

Read both reference files before doing any calendar work:

```bash
cat "${CLAUDE_SKILL_DIR}/../../google-workspace/calendar.md"
```

Also read the checklist reference for operational steps:

```bash
cat "${CLAUDE_SKILL_DIR}/references/operations.md"
```

`02_Goals` is retired (both `Goals for the Week` and `Move the Needle` — see
`references/goals-calendar.md` only if reading historical records).

## Conventions

### 0. Sacred territory — what belongs on the calendar

The calendar is **sacred territory**: only items tied to a real date belong on it. Do not add flexible to-dos, wishes, or multi-step task chains to the calendar — those live in `02_Workbench/` outlines and `00_Weekly_Logs/`.

Only three event types should be created going forward:

1. **Fixed commitments** — appointments, flights, trips, reservations, calls.
2. **Hard external deadlines** — all-day events prefixed `[DEADLINE]` (e.g. `[DEADLINE] Da Lat full-refund cutoff`).
3. **Tickler / wake-up triggers** — all-day events prefixed `[START]` or `[CHECK]` on the earliest date you need to wake up and act or chase someone (e.g. `[START] Book removalist for mid-Apr pickup`, `[CHECK] Nudge HR if visa not filed`).
   Each trigger covers exactly one task. Start its description with
   `Task: <directory name>` (not a path, since paths break when a task changes
   stage), then at most a line or two on why that date. Steps stay in the
   outline. If no task exists yet, create one first.

When a project's anchor date shifts, only these milestone/trigger events move — never a chain of daily tasks.

### 1. Completion marks (summary suffix)

Every event summary belongs to one of these states. Append the symbol **after a space** at the end of the summary — never in the middle or at the start:

| Symbol | Meaning | Example |
|---|---|---|
| (none) | Pending / not yet done | `Deposit for engagement ring` |
| `✅` | Completed | `Book dental appointment ✅` |
| `❌` | Date-bound event that was missed | `Reservation at NOMAD Sydney ❌` |

Why trailing suffix rather than prefix: it keeps the task name visible and readable, especially on mobile calendar views where the start of the title is what you see first. The symbol is a quick scan-time cue after you've already read the name.

### 2. Note prefix (`- `)

Events that are personal reflections, journal entries, reminders, or thoughts — not actionable tasks — get a **hyphen-space prefix** to distinguish them from action items at a glance:

| Format | Example |
|---|---|
| `- <reflection text>` | `- Your so unbalanced it's killing you` |
| (no prefix) | `Deposit for engagement ring` ← actionable |

Why hyphen: it's on the main keyboard screen on every phone keyboard (no emoji switcher needed), quick to type, and visually distinct enough in a calendar list to tell notes from tasks.

### 3. Recurring schedules — never touch the master; use `calendar-create-recurring` for new series

**Creating a new series:** use `calendar-create-recurring`, not `calendar-create`. Pass `--all-day` for all-day series (end date is exclusive — use next calendar day). Always pass `--timezone` explicitly for time-based series; the default UTC may produce events at the wrong local time.

These events are fixed calendar anchors, not tasks. They must never receive a tick, cross, or note prefix:

- `Relationship: Check in w Sam on Progress`
- `Monthly Review`
- `Monthly ETF DCA`
- Any other fixed recurring event

Only update **specific instances** (the event ID with a `_YYYYMMDD` suffix) if needed. Never modify the recurring master. If an instance of a recurring event needs a note, add it to the description rather than the summary.

### 4. Carry-forward rules (legacy triage)

Going forward, flexible tasks should not be placed on the calendar (see Sacred territory above). When triaging older past-due events that are still pending (no ✅, no ❌):

1. **Classify the event:**
   - **Date-bound** — tied to a specific date/time that can't move (flight, reservation, appointment, fixed booking). Mark with `❌` — it's missed.
   - **Actionable task** — something that needed doing but isn't date-specific (pay bills, call someone, buy something). Carry it forward.

2. **Carry-forward mechanics:**
   - Move the event's start/end to the **next available day** on the calendar that doesn't already have a heavy task load.
   - Update the summary as-is (no ✅, no ❌ — it's still pending).
   - Keep the original description intact.

3. **Non-actionable notes from the past:**
   - Past-due notes (prefixed with `- `) are low-urgency — don't carry them forward unless they're still relevant. Use judgment: if it's a permanent insight, move it; if it was situational, let it expire.

### 5. Completion happens on the actual date of completion

When a task is done:
- Update its summary to append `✅`.
- If you completed it on a **different day** than the event was scheduled, move the event's start/end to the date you actually did it. This keeps the calendar as a true record of when things happened, not when they were planned.
- If it's a same-day completion, just append the ✅ — no date change needed.

### 6. What is NOT available (hook-enforced)

The following calendar operations are structurally blocked by the guard hook. Do not attempt them and do not suggest them unless the user explicitly asks and understands the limitation:

- `clear-calendar`, `delete-calendar` — cannot destroy calendars

Deleting events **is** available via `~/bin/agent_scripts/calendar-delete <event-id>` — it pre-fetches the event so you can see what is being deleted, and refuses recurring series masters unless `--force` is passed. Prefer ❌/✅ marks for triage; delete only stale/test events or when the user explicitly asks.

Never modify or delete the recurring event master regardless of hook restrictions.

If the user asks you to do something blocked, tell them it's structurally unavailable and suggest they do it manually.

## Event lifecycle (quick reference)

```
Created as:           "Book dental appointment"
                        ↓
Completed same day:   "Book dental appointment ✅"  (update summary, no date change)
                        ↓
Completed later:      "Book dental appointment ✅"  (update summary + move date)
                        ↓
Missed (date-bound):  "Book dental appointment ❌"  (update summary, leave date)
                        ↓
Carried forward:      "Book dental appointment"     (move date only, no symbol change)
```

## Multi-calendar awareness

**This account has multiple calendars, not just Primary.** Triage covers all of the following — for each one, run the same `calendar-list --from ... --to ... --calendar <id>` pass you'd do for the primary:

| Calendar | ID |
|---|---|
| 00_Primary (primary) | `primary` |
| 01_Important | `<id: see calendar-calendars>` |
| 02_Goals (excluded from triage, see below) | `$GOALS_CALENDAR_ID` |
| 03_Reminders | `<id: see calendar-calendars>` |
| 04_Holiday | `<id: see calendar-calendars>` |
| 05_Habits | `<id: see calendar-calendars>` |
| 06_Tracker | `<id: see calendar-calendars>` |
| Holidays in Australia | `en.australian#holiday@group.v.calendar.google.com` |

The names are display labels the user has renamed before, so match calendars by name. IDs are private and not stored in this repo: run `~/bin/agent_scripts/calendar-calendars` to get them (the 02_Goals ID is `GOALS_CALENDAR_ID` in `~/.config/agent-scripts/env`). If a name here looks wrong, or a `--calendar` call returns `Not Found`, re-run it and update this table. The old `Chores` and `Ideal Week` calendars no longer exist.

**Not in triage scope** (skip these entirely):
- `partner@example.com` — Sam's personal calendar, shared with this account
- The joint partner calendar — not for solo triage
- `02_Goals` — **retired** (both `Goals for the Week` and `Move the Needle` are retired; daily and weekly goals live exclusively in `00_Weekly_Logs/`). Never populate, normalize, roll over, or write to it. Read past instances only if the user explicitly asks for history (`references/goals-calendar.md`).

The `--calendar <id>` flag is accepted by `calendar-list`, `calendar-get`, `calendar-create`, and `calendar-update`.

## Relationship to other skills

This skill works alongside the **google-workspace** skill for calendar I/O operations. The google-workspace skill covers *how* to use the wrapper scripts (`calendar-list`, `calendar-update`, `calendar-create`); this skill covers *what* to write when using them (conventions for summaries, dates, and task states). When doing calendar work, load this skill for the conventions and the google-workspace skill for the command surface.