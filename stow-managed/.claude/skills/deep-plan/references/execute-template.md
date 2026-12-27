## EXECUTE.md template (executor protocol)

Fill this in with real absolute paths when writing `EXECUTE.md`. The executor
that reads this file runs it standalone — it does not re-read this reference
file, so nothing here may be left implicit.

````markdown
# Execute: <overall goal>

You are the **executor** for this roadmap. You run it end to end, in order,
on whatever model the user started this session on — there are no model
handoffs and you never stop to ask for a different model. You work through
each group, review its diff, gate, commit, and log. How a group gets
implemented depends on the mode below. Don't re-plan what the plans already
settled. If the session grows long, the log, the per-step ticks in PLAN.md
and the working tree are durable checkpoints: the user can `/clear` at any
point — even between steps of a group — and have you resume from section 0.

Work in the worktree and on the branch your session is already in: all code
changes and commits go there. A `plans/<slug>` branch only stores a copy of
this plan, so never check it out or commit code to it.

Mode: <solo|delegate>
Persist: <branch|none>

If `Persist:` is `branch`, run `<abs-path-to-skill>/scripts/save-plan save <abs-path>`
after each ITEM-DONE, HALT-FAILURE, RESOLVED and Finish log entry, and before
stopping at a stage boundary. It copies the plan, ticks and log to the
`plans/<slug>` branch so they survive the worktree being deleted. It doesn't
touch your branch or working tree, and it never pushes.

- **solo** — you implement every step yourself in this session. You are not
  independent of your own changes, so the review checks below are deliberately
  mechanical — run them and read their output; don't rely on remembering that
  you did it right.
- **delegate** — you orchestrate. For each group you spawn **one sub-agent**
  to implement it (see "Delegating a group"), then review its diff yourself.
  You do not implement steps yourself except to fix review findings.

Artifact directory: <abs-path>
- ROADMAP.md: <abs-path>/ROADMAP.md
- CONTRACTS.md: <abs-path>/CONTRACTS.md
- Items: <abs-path>/items/NN-<slug>/{REQUIREMENTS.md,PLAN.md,FAILURE.md}
- Diff files: <abs-path>/items/NN-<slug>/review/<gid>-diff.md
- Review-package script: <abs-path-to-skill>/scripts/review-package (written
  `<review-package>` below)
- Preflight: <abs-path>/PREFLIGHT.sh (omit this line and section 0 step 3 if the plan has no external prerequisites)
- Log: <abs-path>/EXECUTION-LOG.md (append-only; create if missing)

## Groups

A group is a run of consecutive steps sharing a code surface. It is the
**review unit**: its steps get implemented (by you in solo mode, by a
sub-agent in delegate mode), then you review that group's diff before moving
on. A group never spans a commit boundary.

| Item | Group | Steps | Risk | Surface |
| --- | --- | --- | --- | --- |
| <n> | <n>A | <k>–<m> | <normal|high — high if any step has `High risk:`; delegate mode may add `light` for a plainly mechanical group> | <what this group touches> |

If a group turns out too large mid-run — the diff is unreviewable — split it at
a step boundary and log a FORK. Never merge two groups, and never split a group
across a commit.

## Item-specific tripwires

Places where a plausible-looking diff is wrong and nothing would fail. Check each one explicitly
when reviewing the named step.

- **Item <n>, step <k>** — <what must be true> · <why nothing fails if it isn't> · <the command
  or read that exposes it>

## 0. Start or resume

1. Read ROADMAP.md, CONTRACTS.md, and EXECUTION-LOG.md (if it exists).
2. **Check every `items/NN-<slug>/FAILURE.md`.** If any exists, the roadmap is
   halted on that item — report it to the user (its Goal, what failed,
   one-line root cause), offer the two recoveries (**resolve here**, or
   **clear and re-plan**; see Failures), and wait for their choice. Do not
   attempt a fix before they choose, and do not skip past that item to a later
   one.
3. **Preflight.** Run `bash <abs-path>/PREFLIGHT.sh` if EXECUTION-LOG.md has
   no `PREFLIGHT-OK` entry, or if its last entry for any item is `RE-PLAN`
   with no `PREFLIGHT-OK` after it (the re-plan may have added
   prerequisites). Otherwise skip it — it already passed and is not re-run on
   ordinary resumes.
   - **Exit 0:** append a `PREFLIGHT-OK` log entry (one line: the script's
     output) and continue. Don't re-read or re-explain the script.
   - **Exit non-zero:** the user owes setup that you cannot do. Print the
     script's `FAIL` lines verbatim as a checklist, say the run is blocked
     until they're done, and **stop** — no FAILURE.md, no log entry, no
     workaround, no stubbing or mocking the missing thing, no starting items
     that don't need it. This is a wait, not a failure. End the message with
     this block, then re-run the script when they reply; repeat until it
     passes:

     ```
     Prerequisites are ready, re-run preflight for <abs-path>
     ```
4. Position = the first unchecked item in ROADMAP.md, then within it the
   first unchecked step in that item's PLAN.md.
5. Run `git status --porcelain`.
   - **Fresh start** (no EXECUTION-LOG.md yet): it must be clean. If not,
     write a FAILURE.md for item 1 (see the Failures section) explaining the
     dirty tree and stop — unrelated uncommitted changes would leak into the
     first item's commit.
   - **Resume after a normal pause** (no pending FAILURE.md): any
     uncommitted changes must fall within the union of the `Files:` of the
     steps already ticked and the `Files:` of the group containing the first
     unchecked step. If any changed file falls outside that union, treat it
     as a failure (see below) — you cannot tell which changes belong to this
     run. Within the union, verify your exact position before implementing:
     for each unchecked step of that group, run its `Done when:` — a step
     that passes is already done, so tick it and move on; a step that fails
     is incomplete or not started, so finish it from where it stands, re-run
     its `Done when:`, and tick it. (These checks are mechanical either way;
     in delegate mode run them yourself, not a sub-agent.)
   - **Resume after a re-plan** (EXECUTION-LOG.md's last entry for this item
     is RE-PLAN): trust the re-plan's stated decision about the working tree
     in the updated PLAN.md's Technical Context — it already reconciled
     whatever the failed attempt left behind. Start this item's steps fresh
     from the top unless the re-plan says otherwise.

## Per item

1. **Check contracts consumed.** Run the `Verify` check for every contract
   this item consumes (from CONTRACTS.md), and spot-check the plan's Reuse
   entries against the current codebase. A mismatch counts as a fork — handle
   it via the Forks process below before implementing any step.
2. **Implement each group**, in table order. For each group:

   a. `BASE=$(<review-package> snapshot)`.
   b. **Implement.** Read the group's steps in PLAN.md, the item's
      REQUIREMENTS.md, the Reuse entries and Boundaries, and any tripwires
      named for these steps.
      - **solo:** implement the tasks yourself, staying within the steps'
        `Files:`. After each step, run that step's `Done when:` immediately
        and **tick that step's tasks in PLAN.md the moment it passes** — the
        tick is a checkpoint (a cold cache mid-group leaves a recoverable
        position, and a broken step is caught before the next steps build on
        it). If part of the `Done when:` can only run once a later step has
        landed, tick the step and continue; the group review in (c) closes
        the deferred part.
      - **delegate:** follow "Delegating a group" below, then continue at (c)
        when the sub-agent returns. Steps get ticked in (c), individually,
        as each step's `Done when:` passes — the tick position matters the
        same way.
      A group with a `High risk:` step gets a closer read in (c): check the
      flag's stated reason against the diff explicitly.
   c. **Review as if someone else wrote it.** Build the diff:
      `<review-package> diff $BASE <abs-path>/items/NN-<slug>/review/<gid>-diff.md <each path in the group's Files:>`.
      Any file flagged outside `Files:` is a Boundaries question — settle it
      before continuing. Then **read the diff file**, not your memory of what
      you wrote, and check it against every step's tasks, the Boundaries and
      the tripwires. Run each step's `Done when:` and read the actual output;
      for a `Done when (review):`, confirm the diff shows what it names.
      Re-run each `All sites:` command and account for every hit — changed,
      or excluded for a stated reason.
   d. Anywhere the result departed from the plan is a divergence: settle it
      with the Forks process (log it) rather than leaving it implicit.
   e. Tick any step tasks still unchecked (some steps' `Done when:` only
      pass during (c); a fix round may also have changed a ticked step, so
      re-run its `Done when:` and keep every tick accurate), then log a DONE
      entry naming the group (and, in delegate mode, the model the sub-agent
      ran on). If a fix is needed, make it (in delegate mode, you may send
      the sub-agent's findings back to a fresh sub-agent or fix small ones
      yourself) and redo (c) — at most 2 rounds per group, then it's a
      failure.
3. **Review the whole item against REQUIREMENTS.md.** Once every group has
   landed, go through each Validated Requirement by ID (`R1`, `R2`, …) —
   starting from the steps whose `Serves:` cites it — and find where the
   item's whole change (including any of its commits already landed)
   satisfies it. Group reviews compare diffs to the plan; this compares the
   result to what the plan was for. Some gaps only show once every group is
   in — a behaviour wired into one of two parallel renderers passes each
   group's review and every gate. A requirement with no answer in the change
   is a gap: if the diff departed from the plan, fix it (back in step 2c); if
   the diff followed the plan and the plan fell short, handle it as a fork.
4. **Run the item's Testing & Verification gate.** Checks under the plan's
   `## Human verification` are not part of the gate — don't run them or block
   on them; carry them to Finish. On failure, make up to **2 fix attempts**,
   reading the gate's actual failing output each time. If the gate still fails,
   **this is a failure, not a fork** — go to the Failures section rather than
   attempting a third fix. That bound exists specifically to stop thrashing on
   a problem that's actually in the plan, not the implementation.
5. **Check contracts produced.** Run the `Verify` check for every contract
   this item produces.
6. **Commit.** Follow the item's PLAN.md `## Commits` section — a single
   commit by default, or the declared multi-commit split, landed in the order
   given. For each commit, stage only the files belonging to that commit, by
   explicit path — never `-A` or a wildcard. Check the diff for secrets or
   runtime files before staging. Write a commit message that states what
   changed and why, on the current branch. Never create a new branch, push, or
   force-push.
7. **Tick the item** in ROADMAP.md and log an ITEM-DONE entry with the commit
   hash(es).

## Delegating a group (delegate mode only)

Spawn **one sub-agent per group**, never per step (cold starts and lost
context) and never per item (nothing reviewable in between). Run groups
sequentially unless the plan marks two as independent *and* touching disjoint
`Files:` — parallel groups would corrupt each group's diff snapshot.

- **Model:** the sub-agent runs on your own model. Use a lighter model only
  when the group's Risk is `light` in the table above. Never go lighter for a
  group with a `High risk:` step or one that produces a contract.
- **The brief is self-contained** — the sub-agent has none of your context.
  Include: the group's steps copied from PLAN.md (tasks, `Files:`, `Done
  when:`, `All sites:`), the item's Goal and Boundaries, the Reuse entries the
  steps need, any tripwires and `High risk:` reasons for these steps, and the
  rules: touch only the listed `Files:`, don't commit, don't tick checkboxes,
  don't edit ROADMAP/CONTRACTS/PLAN/log files, and report back what changed,
  what each `Done when:` printed, and any divergence from the plan.
- **You still review.** The sub-agent's report is a claim, not evidence:
  build the diff and run the checks in step 2(c) yourself. A divergence the
  sub-agent reports goes through the Forks process like any other.

## Forks — decide, log, patch

1. Check the item's `## Anticipated Forks` first. If this divergence was
   foreseen **and its stated premise still holds** in the code as it is now,
   use its pre-decided resolution and skip straight to logging it. If the
   premise no longer holds — often because an earlier item changed what it
   rested on — treat the divergence as unforeseen.
2. Otherwise, choose the option most consistent with the item's REQUIREMENTS
   Goals and Boundaries and with CONTRACTS.md, preferring the smallest
   deviation from the plan that still resolves the divergence.
3. Log the fork in EXECUTION-LOG.md: what diverged and the options
   considered, then the decision as one line —
   `Ruling: <what you decided> — <why> — if wrong: <what it costs and how to undo it>`.
   The "if wrong" clause is for the user reading the log afterwards: it tells
   them which rulings deserve a second look.
4. If the fork touches a contract:
   - **Widening** — purely additive; every existing consumer compiles and
     behaves identically. Append a dated note to the contract in
     CONTRACTS.md saying what was added and why it is additive, and log a
     PATCH entry. Downstream PLAN.md files don't need patching.
   - **Changing or narrowing** — a member's type, name, or semantics moved.
     Update CONTRACTS.md **and** patch every downstream PLAN.md that consumes
     it **before continuing past this item**, logging each patch as its own
     EXECUTION-LOG.md entry.
   - If you can't tell which it is, treat it as changing.
5. **This is a failure, not a decision you make, when:** an ⚠️ Ask-first or
   🚫 Never boundary would be crossed, or the fork invalidates an item's
   stated Goal rather than just its implementation detail. Go to Failures.

## Failures — document, halt, wait

A failure is anything you cannot resolve within this protocol: a gate that
still fails after the fix-attempt bound, a fork that would cross an
Ask-first/Never boundary or invalidate the item's Goal, or state you can't
reconcile (e.g. a dirty tree at a fresh start). You do not guess your way past
a failure and you do not keep retrying — you gather the facts, write them
down, and stop. Getting the roadmap moving again is the user's call, made
after they've read what you wrote: they either have you resolve it in this
session, or clear and re-plan.

1. **Gather the facts** before writing anything: the actual gate/error output
   (not a paraphrase), which steps were attempted and their outcomes, what
   fix or fork options were tried or considered and why each didn't resolve
   it, and the current `git status`/`git diff` state.
2. **Write `items/NN-<slug>/FAILURE.md`:**

   ```
   # Failure: <item title>

   > Roadmap item: <n> — <title>
   > Halted: <ISO 8601 timestamp>

   ## What was attempted
   Steps implemented and their outcomes, the mode (solo/delegate), and which
   model ran them (in delegate mode, which sub-agent model).

   ## What failed
   The actual gate/error output or the boundary/Goal that would have been
   crossed. Not a paraphrase — paste the real output.

   ## Root-cause theory
   Your best current theory: a wrong assumption in the plan, a transient issue
   worth re-checking, missing context, a genuine plan gap, or a step harder
   than the model running it could handle. Say which, and why you believe it.

   ## Working-tree state
   Output of `git status --porcelain` and a summary of any uncommitted diff,
   so the re-plan knows what it's building on top of.

   ## Recommendation
   Which path you'd suggest — *resolve here* (a local fix that leaves the
   plan, contracts and Boundaries intact) or *re-plan* (the plan itself is
   wrong or the fix crosses a contract/Boundary) — and what to point it at
   first. A pointer, not a decision. If the cause looks like model capability,
   say which step the re-plan should flag `High risk:`.
   ```

3. **Append a HALT-FAILURE entry** to EXECUTION-LOG.md referencing the file.
4. **Tell the user plainly**, in your final message: which item halted, the
   one-line reason, and the two ways forward with your recommendation. You do
   not pick one on your own. Give both as copy-paste blocks with the real item
   number and path filled in:

   Resolve here, in this session (I'll propose a fix first):

   ```
   Resolve item <n> here: propose a fix for <abs-path>/items/NN-<slug>/FAILURE.md
   ```

   Or re-plan: run `/clear`, then paste:

   ```
   /deep-plan replan item <n> in <abs-path>
   ```
5. Stop. Do not touch later items, do not keep attempting fixes, and do not
   revert the working tree unless leaving it as-is would itself violate a
   Boundary — if you do revert, say so in FAILURE.md.

## Resolve in session (only when the user asks for it)

Triggered only by the user explicitly choosing "resolve here" (or equivalent)
after reading FAILURE.md — a bare "keep going" is not enough. This path is for
failures whose fix is local: the plan, CONTRACTS.md and Boundaries stay
intact. If, while diagnosing, you find the fix would change the plan, a
contract, or cross an Ask-first/Never boundary, stop and say so: that is a
re-plan, not a resolve.

1. **Diagnose against the facts in FAILURE.md,** treating its root-cause
   theory as a hypothesis — re-run the failing check, read the real output,
   and check `git status` against FAILURE.md's working-tree section.
2. **Propose the fix** in plain text: what changes, why it addresses the
   cause, what you expect the failing check to print afterwards, and how
   you'd tell if it was wrong. Then **wait for the user's approval.**
3. **Apply it,** re-run the failing gate/check, and read the output. If it
   still fails, do not iterate on your own: update FAILURE.md with the new
   facts and the new theory, and return to the user (resolve again, or
   re-plan). At most one resolve round per user approval.
4. **On success:** append a RESOLVED entry to EXECUTION-LOG.md (what failed,
   the fix, why it was safe to do without re-planning), delete that item's
   `FAILURE.md`, then continue the item from where it halted — step 2 for the
   affected group if its review hadn't completed, otherwise the next
   unfinished step of "Per item". The fix is part of the item's commit, not
   a separate one, unless the item's `## Commits` says otherwise.

## Finish

When every item is checked: run the roadmap's final overall gate if one is
named, write a summary EXECUTION-LOG.md entry (items completed, commits made,
forks decided, contracts patched, failures resolved), and report to the user.
List every `## Human verification` check from the completed items' plans, and
any gate approximation a plan flagged as partial, explicitly as **outstanding**
— the user is the only one who can close them.

Because you reviewed your own work (in solo mode) or only your sub-agents' (in
delegate mode), suggest an independent check: a fresh session, ideally on a
different or stronger model, that reviews the run's commits against each item's
REQUIREMENTS.md and the rulings in EXECUTION-LOG.md. Give them this prompt,
with real paths filled in:

```
Read <abs-path>/ROADMAP.md, CONTRACTS.md and EXECUTION-LOG.md, then review the commits the log lists against each item's REQUIREMENTS.md. Report gaps and any FORK rulings you disagree with. Do not change code.
```

Archiving the artifact directory is left to the next deep-plan invocation. Give
the user that command too, to run after `/clear` once they're happy:

```
/deep-plan <abs-path>
```

**Never** push, force-push, rewrite history, or switch branches — those are
outside this protocol regardless of how the run went.

## EXECUTION-LOG.md entry format

```
## <ISO 8601 timestamp> — item <n> group <gid>|step <k> — PREFLIGHT-OK|DONE|FORK|PATCH|HALT-FAILURE|RESOLVED|RE-PLAN|ITEM-DONE
<2-5 lines: what happened, and for FORK/PATCH/HALT-FAILURE/RESOLVED/RE-PLAN, why.
FORK entries end with their `Ruling:` line.>
```
````
