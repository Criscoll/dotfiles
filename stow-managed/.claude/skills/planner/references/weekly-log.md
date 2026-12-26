# Weekly Log Conventions

Structure and wording rules for week files and `capture.md`. Marks, item order
and parent ticking follow the list rules in `SKILL.md`.

## Files

```
02_Workbench/
    00_Weekly_Logs/
        capture.md          — persistent un-triaged inbox
        2026-W43.md          — flat, current year (<ISO-year>-W<ISO-week>.md)
        2026-W44.md          — current week
        2025/                — past years, archived after year-end
            2025-W40.md
```

If `00_Weekly_Logs/` doesn't exist yet, create it (and an empty `capture.md`)
before writing the first week file.

## Week File Structure

```markdown
# 2026-W44 (Oct 26 – Nov 01)

# Today (Mon Oct 26)

- [x] Email Bank A, Broker B and Lender C to call off the settlement
- [ ] Book the Stopover hotel for Thu 19 – Sun 22 Nov

# Weekly Goals

- [x] Renew car registration
- [ ] [Home Refinance BankA to LenderC](../03_Active/Home_Refinance_Mortgage_BankA_to_LenderC/outline.md)
    - [x] Emails sent to Bank A, Broker B and Lender C to call off the settlement
    - [ ] Bank A's written confirmation of the cancellation received (by Tue 27 Oct)
- [ ] [Overseas Trip](../03_Active/Travel_Overseas_Trip_2026_2027/outline.md)
    - Stopover hotel booked and rail tickets purchased
- [ ] ~Investigate flaky CI~

# Waiting For

- Marriage certificate from Lena (chase if not arrived by Fri 09 Jan)

# Progress

Sun Oct 25 — Drafted the Stopover skeleton; refinance emails still unsent.
```

Section order is Today → Weekly Goals → Waiting For (optional) → Progress.

## `# Weekly Goals` — what this week must deliver

One checkbox is one task (or standalone outcome) for this week.

- **Pass the outcome test.** Something concrete must exist afterward — a message
  sent, a booking made, a decision written into the outline, a payment made.
  Rewrite vague verbs (`research`, `look into`, `follow up`, `figure out`,
  `explore`) into the concrete result:
  - *Vague:* "Look into backup options for the NAS" → *Concrete:* "Backup target
    and replication model decided and written into the outline"
  - *Vague:* "Follow up with the photographer" → *Concrete:* "Reply sent accepting
    or declining the 3-hour quote"
- **Success line** — a short, objective sub-item naming a yes/no end state
  ("Stopover hotel booking finalised"), not steps or hedging. No label prefix.
  Add a trailing deadline only when it matters ("by Tue 27 Oct").
- **Task-linked goal** — `[Task Name](relative/path/to/outline.md)` (for
  `gf`/`gx` in nvim; path relative to the week file). Requires at least one
  success line. Each task appears **once** per week, however many success lines
  it has.
- **One line vs several.** Single success line → plain bullet (the goal's box is
  its tick). Two or more → each line gets its own checkbox, and the goal is their
  parent.
- **General goal** — plain text with no link for standalone outcomes. Add a
  success line only if "done" is arguable; if it needs several, promote it to a
  task (see `SKILL.md`, Task Work) and link it.
- **No further nesting.** One level of success lines only — steps belong in
  `outline.md` or `# Today`.
- **Ticking.** Tick a success line only when its outcome exists, never just
  because a Today entry was ticked. A goal done this week does not mean the task
  is done (`outline.md` owns that).
- **Carrying over.** Keep the link, rewrite success lines for the new week's
  focus; ask whether unmet lines still stand (see rollover).

## `# Today (<Day Mon DD>)` — today's focus

Flat checklist of what today is for. If the heading date differs from Melbourne
today, the section is stale — run `references/today-rollover.md` before adding
anything.

- **Specific enough to start without thinking** — passes the same outcome test.
- **Loosely tied to weekly goals.** If an entry serves no goal, note it in one
  line and let the user decide (missing goal vs distraction).
- **Flat, no sub-bullets.** Flag if the list looks too long for one day rather
  than appending silently.
- When ticking a Today entry satisfies a success line, point it out and tick the
  line (and goal, if last open line) if the user agrees.

## `# Waiting For` (optional) — external blockers

Short list of items blocked on other people, each with who and a follow-up date.
Omit the section when empty. Review at weekly rollover so external delays
surface before blowing a deadline.

## `# Progress` — scratch space

Free prose, no checkboxes. Holds folded finished days (one dated line per day)
and week-close `Reflection — <Task> (carried Nx): …` lines.

## `capture.md` — un-triaged inbox

Single persistent file at `00_Weekly_Logs/capture.md` for items that aren't
tasks or this-week priorities yet. Append freely, one item per line. Do not
triage opportunistically — batch-triage at weekly rollover.
