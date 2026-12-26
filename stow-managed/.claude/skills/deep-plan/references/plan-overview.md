## Plan overview (shown at the Plan gate)

The user audits this instead of reading every PLAN.md. It must let them answer,
in a few minutes: what will change, why each change exists, what am I agreeing
to, and what do I have to do. A plain list of steps fails that test, because it
doesn't say what problem each one solves.

Show it in the chat, not as a file: the PLAN.md files stay the only source, so
there is no second copy to go stale. Build it by re-reading them from disk, not
from memory. The user's `//` notes go in the plan files.

### Sections, in this order

Leave out a section that would be empty. Everything else is required.

**1. Status line.** Items, steps and planned commits; any commits that can't be
counted yet, such as possible fixes; and that nothing has been implemented or
committed.

**2. Choices you accept by approving.** Every settled Key Decision that changes
what the user sees, does, spends or can undo. Leave out purely internal ones,
and say how many were left out.

| Item | Choice | What it means for you | Alternative |
|---|---|---|---|

Mark the ones the user already decided, so they can skim past them.

**3. Totals.** Only for more than one item. Items as rows; steps and commits as
columns, with commits split by stage if there are stages; a total row.

**4. Changes by commit.** The core of the overview. One heading and one table
per item:

| Commit | Why | Steps |
|---|---|---|
| **1.1** <commit message from the plan> | <the problem it solves> | 1. <short name><br>2. <short name> **(high risk)** |

- Number commits `<item>.<n>` in landing order. Keep the plan's step numbers,
  even where a commit takes them out of order.
- Every step appears exactly once. Steps that commit nothing of their own, such
  as checks on a device, get a last row named for what they are.
- Add a Stage column only when the roadmap has stages.
- Mark each `High risk:` step. Below the table, give one line per marked step:
  what could be wrong without any test failing.

**5. Where the work moves.** Only when the run changes machine or session. One
row per move, including any manual rollout at the end:

| # | When | Move | Why it can't stay where it is | What you do |
|---|---|---|---|---|

**6. What you need to provide.** Every `P<n>`, grouped by the stage that needs
it. Say which ones can be done now.

| ID | What you need | Why |
|---|---|---|

**7. Good to know.** Short bullets for what the tables hide: accepted limits,
effects outside the repo (services restarted, packages installed, data moved or
deleted), checks only the user can do, and what the consistency pass changed.

**8. Next step.** The approve and notes commands from SKILL.md's "Handoff
commands".

### Writing the Why column

This column is what makes a quick audit possible, so it gets the most care.

- State the problem as it is today and what it costs the user, in one or two
  plain sentences. Take it from REQUIREMENTS.md or the plan's Technical Context,
  and don't claim more than they support: "could" for a risk, "does" only for
  behaviour that was confirmed.
- Don't repeat the change. "Adds a local store" is not a why; "Queued messages
  live only in memory, so closing the app loses them" is.
- For groundwork with no visible effect, name what would go wrong without it:
  "Paste and focus code is tied to the current box, so swapping it in one go
  could break things unnoticed."
- If you can't state the problem, the commit may not be needed. Check the plan
  before writing something vague.

Use words the user knows. Leave requirement and contract IDs, file paths and
symbol names in the plans.

### Check before showing it

- Step totals match `rg -c --no-ignore '^### Step ' <dir>/items/*/PLAN.md`, and
  commit totals match the plans' `## Commits` sections.
- Every step is in one row, and every `High risk:` step is marked.
- Every `P<n>` in the REQUIREMENTS.md files is listed.

A mismatch usually means a plan is wrong, such as a step that no commit covers.
Fix the plan, then the overview.

### When to show it again

- **After a round of notes:** only the rows that changed, plus new totals.
- **After a re-plan:** the full tables for the re-planned item, and changed rows
  only for items patched downstream.
- **One-item roadmap or `[quick]` item:** same sections. Most will be empty, so
  it stays short.
