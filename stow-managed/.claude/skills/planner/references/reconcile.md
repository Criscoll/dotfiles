# Reconcile — log and outlines

Compare the focus week's log and the active outlines. Find where they disagree,
and turn each disagreement into a question with a proposed fix. Every rule here
sits under the trust rules in `SKILL.md`.

## 1. Build the map

For each goal and success line in the focus log's `# Weekly Goals`:

- **Outline match(es).** Search the linked task's `outline.md` for the steps the
  line covers. If the item obviously belongs to another active outline, search
  that one instead.

Matching is semantic, not string equality. One line can map to several steps,
and several lines can map to one step. Keep a list of what's unmatched on each
side: those become discrepancies.

Worked example (W43). The Overseas Trip goal has three success lines:

| Log success line | Outline (`Travel_Overseas_Trip_2026_2027/outline.md`) |
|---|---|
| Stopover skeleton for Thu 19 – Sun 22 Nov written… | the Stopover itinerary items |
| Stopover hotel booking finalised | "Try to book better hotel for the stopover…" |
| Train / bus tickets booked | the transport booking items |

## 2. Discrepancy kinds

Each kind lists the fix to propose. The trust rules decide what's proposed and
what's asked.

1. **Completion mismatch.** One side is marked done and a matching item on the
   other isn't. Propose `[x]` on the lagging side, subject to the granularity
   guard.
2. **Meaning drift.** The same item appears with a different scope, date or
   target on each side. Ask which version is current, with the log's version as
   the recommended option, then update the other side.
3. **Outline contradiction.** A log line is something the outline shows as moot,
   superseded or cancelled. Propose a strike on the log line, adding
   `— <reason>`. Example: the refinance outline's "Status (2026-10-23): Lender C
   declined; the refinance is off" makes any live line that assumes the
   refinance proceeds moot.
4. **Outline-only news.** An outline completion, or an open item due this week,
   changes whether a weekly goal is met. Propose ticking the goal or adding a
   new success line. The log is allowed to be a subset of the outlines, so only
   surface items that affect a goal or carry a deadline this week.
5. **Link rot.** A task link in the focus week's log returns 404. Fix the
   relative path by searching `03_Active/`, `02_Backlog/` and `04_Archived/` by
   task name. If the task was archived, ask before treating the goal as live.

6. **Stale outline headings.** An outline's `## Now` is empty or holds finished
   items, or a `Milestone:` / `Deadline:` date has passed with items still open.
   Propose the moves per `task-management`; for a passed date, ask for the new
   date or whether the items are dropped.

The granularity guard turns some completion mismatches into conflicts. Example:
log `[X] Emails sent to Bank A, Broker B and Lender C…` while the refinance
outline still has `[ ] Email Lender C`. Ask whether the log tick is premature or
the outline is stale. Don't propose ticking either side.

## 3. Question shape

Ask one question per discrepancy, or per cluster of discrepancies that share an
answer (e.g. two log lines the same outline status makes moot). Order the
options this way:

1. The proposed fix, labelled "(Recommended)".
2. The alternative direction (e.g. "untick the log" instead of "tick the
   outline").
3. "Leave as-is".

Each option's description must name exactly which side(s) change and the text
that will be written. The user is confirming a write, not an idea.

## 4. Apply mechanics

- **Log edits** follow `SKILL.md`:
  - Order lists done, then active, then struck.
  - A goal's box mirrors its lines: tick it when the last open line is ticked.
  - Write new ticks as `[x]`.
- **Outline edits** follow `task-management`:
  - Order lists done, then active, then `~cancelled~`.
  - A parent is ticked only when all its children are.
  - When you strike a line, add a short `— <reason>`.
