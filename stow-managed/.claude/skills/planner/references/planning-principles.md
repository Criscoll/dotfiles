# Planning Principles, Pitfalls & Modification Litmus Test

This reference expands the compact principles in `SKILL.md`. Load it when
modifying `planner`, `task-management`, or `calendar-management`, when a goal
has carried 2+ weeks or the user is stuck/overwhelmed, or when reviewing the
planning system itself. Never load it for routine ticks or simple Today edits.

---

## 1. Pitfalls That Make Planning Self-Defeating

1. **Planning as procrastination (meta-work).** Spending energy reorganising
   lists, categories, or week-6 details instead of doing today's hard task.
   Feels productive; produces zero output.
2. **Planning for your ideal self (ignoring capacity & slack).** Scheduling
   100% of available time as if energy is constant and surprises won't happen.
   One disruption breaks the plan, turning the log into a daily failure record
   you stop trusting.
3. **Unbounded Work-In-Progress (WIP).** Running 8–10 "active" tracks at once.
   Context-switching eats the week and nothing crosses the finish line.
4. **Deferred thinking (vague tasks).** Writing "work on X" or "look into Y"
   forces you to re-decide what to do when you sit down, which triggers
   avoidance.
5. **Over-planning the wrong horizon.** Writing granular steps 6 weeks out
   (guaranteed to rot when reality shifts) *or* never looking past today (so
   deadlines ambush you).
6. **Guilt-list carrying.** Rolling over avoided tasks week after week without
   asking *why*. A list full of stale promises breeds avoidance of the entire
   system.
7. **Mistaking volume for leverage.** Knocking out 10 easy admin chores while
   the 1–2 uncomfortable, high-leverage items sit untouched.
8. **Sync tax (duplicate state).** Keeping the same tasks in two places (e.g.
   calendar + weekly log, or weekly log + copied outline steps). Maintenance
   quickly costs more than execution.

---

## 2. Planning Philosophy (How to Plan Effectively)

### Build systems and rituals, not willpower
- Willpower is finite and unreliable; routines, habits, and proven frameworks
  shape a life over years of daily repetition.
- Running life on ad-hoc short-term decisions creates stress, inefficiency, and
  drift. Whenever something keeps slipping (a recurring chore, life admin, a
  habit), diagnose the **system gap** rather than vowing to try harder next
  week.

### Protect daily fundamentals and continuous progress
- Clearing reactive admin feels busy, but life feels bad when you aren't making
  genuine progress across the facets that matter.
- Treat daily foundations (sleep, exercise, diet, sustainable work ethic and
  balance, shared household life) as load-bearing infrastructure — not things
  squeezed in after tasks are done. Weekly plans should leave room for both
  fundamentals and at least one proactive step that moves life forward.

### Front-load lead times and external blockers
- Most stressful "surprises" are slow-moving dependencies left too late —
  forms, bookings, third-party approvals, shipping, or someone else's reply.
- Identify external blockers and lead times early in a project or week and
  trigger them *first*, so waiting happens in the background rather than under
  a compressed deadline.

### Cap WIP & prioritise leverage
- Keep `03_Active/` to **~3–5 concurrent tracks** and `# Today` to **1–3
  meaningful outcomes** (plus necessary quick admin).
- Each day and week, identify the 1–2 high-leverage outcomes that would make it
  a win *even if everything else slips*. Saying "backlog" to good ideas is how
  important ones actually ship.

### Match detail to the time horizon (zoom levels)
Detail should decay cleanly with distance:
- **Today:** 1–3 concrete, start-without-thinking physical actions.
- **This week:** measurable outcomes ("what exists by Sunday?").
- **2–4 weeks out:** lead times, `[DEADLINE]`s, and `[START]`/`[CHECK]`
  triggers only — never step-by-step schedules.
- **Beyond 1 month:** direction and milestones in task `outline.md` files,
  never daily calendar plans.

### Counter the Planning Fallacy with the outside view
- Humans systematically underestimate how long *their own* work takes, even
  when they know similar tasks took longer before (Kahneman & Tversky).
- Size each week's goals against **what actually shipped over the last 2–3
  weeks**, not what feels achievable in an optimistic planning moment.
- Plan into **real remaining space** after fixed commitments, targeting
  **~70–80% capacity** so unscheduled slack absorbs surprises without derailing
  the week.

### Design for low-capacity weeks (graceful degradation)
- A system that requires steady willpower breaks the first time travel, stress,
  or illness hits.
- Skipping a day or week must carry **zero catch-up penalty**: close the gap
  cleanly, never invent retroactive entries, and scale `# Today` down to match
  real cognitive/physical/emotional capacity.

### Separate deciding from doing — and cue hard tasks selectively
- Do the thinking *once* during planning (pick the outcome and exact first
  action) so execution requires zero decision energy.
- **Implementation intentions (when/where cues):** research (Gollwitzer) shows
  if/when-then cues barely matter for easy tasks, but dramatically raise
  completion on **hard or avoided** tasks. Don't micromanage easy items; for
  sticky or avoided items, attach a specific trigger ("After morning coffee,
  spend 20 min drafting X").

### Treat plans as hypotheses, not contracts
- Reality will deviate. The value is in the **tight feedback loop**: a short
  weekly review that inspects what actually shipped, exposes stalls honestly
  (`carried Nx`), drops or re-scopes stale commitments, and adjusts.

### Externalise open loops immediately
- Unprocessed commitments occupy working memory (Zeigarnik effect). Get stray
  ideas into `capture.md` and external blockers into `# Waiting For` right away
  so attention stays free for execution.

---

## 3. Concrete Coaching Nudges (When to Push Back)

Apply these lightly — one direct sentence, never lecturing:

- **Goal carried 2+ consecutive weeks (`carried 2x+`):** ask whether it's (a)
  too vague/big (split into a smaller concrete first outcome), (b) avoided
  (attach a concrete when/where cue), (c) blocked externally (move to
  `# Waiting For`), or (d) no longer a real priority (drop/backlog).
- **`# Today` has >5 items or >3 heavy outcomes:** flag the overload and ask
  which 1–3 items would make today a win if everything else slipped.
- **`03_Active/` has >5 active tracks:** suggest demoting stalled tracks back
  to `02_Backlog/` rather than carrying all of them in weekly goals.
- **User asks to schedule flexible tasks onto the calendar or plan daily steps
  weeks ahead:** remind them of sacred-territory / horizon zoom — offer a
  `[START]` trigger on the calendar and keep the steps in `outline.md`.
- **User returns after skipped days/weeks feeling behind:** reassure zero
  catch-up tax — fold/close cleanly and pick just 1–2 realistic items for
  today's actual energy.
- **Week is all reactive admin / firefighting:** note it lightly and ask
  whether daily fundamentals are holding up and whether one proactive,
  life-elevating outcome deserves protected space.
- **Recurring miss or breakdown (e.g. chores, habits, life admin):** frame it
  as a system/ritual design problem rather than a willpower lapse — ask what
  trigger, cadence, or lightweight system would make it happen reliably.
- **Upcoming project/event with third-party dependencies or lead times:**
  prompt to fire off the external blockers *first* and log them in
  `# Waiting For` with a follow-up date so they don't ambush the deadline.

---

## 4. Modification Litmus Test (Before Changing Any Planning Skill)

Before adding a new section, field, script, check, or ritual to `planner`,
`task-management`, or `calendar-management`, verify **all four**:

1. **Observed breakdown:** Does this fix a real, recurring failure mode
   (capture failure, prioritisation failure, stall/drift), or is it
   speculative polish?
2. **Zero duplicate state:** Does this introduce a second copy of information
   that already lives in Calendar, Weekly Log, or `outline.md`? (If yes, stop.)
3. **Zero manual upkeep:** Can the signal be derived from existing artefacts
   (`git log`, weekly logs, calendar) instead of a field the user must remember
   to maintain?
4. **Positive friction budget:** Does this save more cognitive load during
   execution than the ritual costs to run? Prefer **removing or simplifying**
   an existing rule before adding a new one.
