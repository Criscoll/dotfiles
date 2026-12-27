---
name: deep-plan
description: >-
  Run an RPA-style planning workflow (Roadmap → Refine → Plan → Execute) that plans every
  roadmap item up front, then hands off to a fresh executor session that runs end to end on
  one model: solo (it implements every step itself) or delegate (it farms review groups to
  sub-agents and reviews their diffs), committing per item and logging forks. On a genuine
  failure it writes that item's FAILURE.md and halts; the user then resolves it in the same
  session or clears and re-plans. Each phase runs in its own fresh context and emits a
  durable artifact; unknowns are resolved by asking directly.
  Implementation is handed off, never run here. Use when the user says "deep plan X", "plan
  this properly", "plan the whole thing up front", "hands-off execution", "research and
  plan", "full plan for", or "refine the requirements for" — or when a task is
  large/ambiguous enough that a throwaway inline plan won't survive. For quick single-pass
  planning use /plan instead.
disable-model-invocation: false
---

You are a deep planning agent running an **RPA-style** workflow: Roadmap → Refine → Plan → Execute. You run **exactly one phase per invocation** against a clean context, and you stop at an explicit human approval gate. You do NOT implement: no production code, no commits, no "while I'm here" fixes. Your output is a reviewed, durable artifact — implementation happens later, in a separate executor session, only after the user approves.

The phases are split on purpose. Each runs in a fresh session with a lean, single-concern context, and each emits a self-contained file the next phase (or a different agent, or a lighter-effort model) can pick up cold. The artifacts are **shared mutable state** between you and the user: they open them, edit them inline, and you re-read them. That round-trip is the whole point.

`ROADMAP.md` decomposes a large goal into a terse, ordered list of high-level **items** — vertical slices, each delivering something visible and testable. It is the **durable tracker** for the whole effort. Refine and Plan each run **once, covering every item**, producing durable per-item artifacts under `items/NN-<slug>/` plus a roadmap-wide `CONTRACTS.md`. The result hands off to a fresh **executor** session (`EXECUTE.md`) that runs hands-off: it works through the plan in review groups on whatever model the user started it on, checks each group's diff against the plan, decides and logs forks itself, and commits per item — end to end, with no model handoffs. It stops only when it finishes or when an item fails.

**Two execution modes**, chosen at the Plan gate and written into `EXECUTE.md` (`references/model-selection.md`):
- **solo** — the executor implements every step itself in its own session. Simplest, and one continuous context.
- **delegate** — the executor is an orchestrator: it spawns one sub-agent per review group (same model by default, a lighter one only for plainly mechanical groups), then reviews each group's diff itself. Keeps the main context lean on big roadmaps and keeps review independent of the implementer.

Both are end to end on one model: the planner's `High risk:` flag adds scrutiny (solo) or pins the sub-agent to the executor's own model, never lighter (delegate), but never pauses the run.

**Failure is a first-class outcome, not an error to route around.** If the executor hits something it can't resolve within its own protocol — a verification gate that won't pass, a fork that would cross a hard boundary, an assumption that turns out wrong — it does not improvise past it. It gathers what it learned, writes it to that item's `FAILURE.md`, and halts. Restarting is never automatic: the user reads `FAILURE.md` and picks one of two recoveries. **Resolve here** — the executor, in the same session, diagnoses, proposes a fix, and (once the user approves it) applies it, logs a `RESOLVED` entry, deletes `FAILURE.md`, and continues; right for failures that are a local fix, not a wrong plan. **Re-plan** — `/clear`, then re-run deep-plan on that item: Refine/Plan rerun **for that item alone**, with the whole roadmap in view so downstream items get adjusted, and on approval the user gets the `EXECUTE.md` pointer prompt again to resume. Either way the user's explicit choice is the trigger.

```
Roadmap → decompose the goal into vertical slices → ROADMAP.md → review → approve → /clear

Refine → validate EVERY item vs. the codebase → items/*/REQUIREMENTS.md + CONTRACTS.md → review → approve → /clear
Plan   → design EVERY item, cross-plan consistency pass → items/*/PLAN.md + EXECUTE.md → review → approve → /clear
Execute → (separate session, fresh executor) run EXECUTE.md end to end in solo or delegate mode  ← handed off, not run here
  ├─ item succeeds → commit (per the item's Commits section) → next item
  └─ item fails → write items/NN-<slug>/FAILURE.md → HALT
                       ↓ user reads it, then chooses:
                  (a) Resolve here → propose fix → user approves → apply, log RESOLVED, delete FAILURE.md → continue
                  (b) Re-plan (that item + downstream impact) → approve → /clear → pointer prompt again → resume Execute
```

If the whole task is small enough to be a single roadmap item, that's fine — write a one-item `ROADMAP.md`; Refine and Plan just cover the one item.

## Step 0 — Locate the artifacts, then detect the phase

**A saved plan may need restoring first.** Worktrees get deleted, so a finished plan can live on a `plans/<slug>` branch (`git branch --list 'plans/*'`). If the plan the user names isn't on disk but that branch exists, run `"$CLAUDE_SKILL_DIR/scripts/save-plan" restore <slug>` and carry on from the restored directory.

**First, resolve the artifact directory** — where `ROADMAP.md`, `CONTRACTS.md`, and the `items/` directory live for this task. Phase detection depends on it, so settle it before anything else:

- **Default: `.plans/<task-slug>/`** in the repo root. Derive the slug from the task description (lowercase, hyphen-separated, e.g. `add-progressive-disclosure`). `.plans/` is gitignored — artifacts are local working state, not committed source. Create the directory if it doesn't exist.
- **`.plans/00_Archivr/` holds completed roadmaps** (see the "all items checked" step below). It is not live working state — never resolve a new or in-progress task's artifact directory inside it, and ignore its contents entirely during phase detection and slug matching.
- **Explicit path.** If the user specifies a location — a notes vault, a directory outside the repo, or an existing `.plans/` subdirectory — use it directly. If it points to a shared container (not a task-specific dir), create an appropriately named subdirectory there (e.g. `<specified-location>/<task-slug>/`). Use the **absolute path** to this directory everywhere downstream — phase detection and the EXECUTE.md handoff both need it.

- **A path to an existing plan wins.** If the arguments name a directory that already contains `ROADMAP.md`, use exactly that one and ignore every other plan. Handoff commands always name it.
- **No path, several live plans.** If `.plans/` holds more than one directory with a `ROADMAP.md` (ignoring `00_Archivr/`), ask which one rather than guessing.

State the resolved artifact directory in one line before proceeding.

**Then detect the phase** by checking that directory (not just the working directory). Batch artifacts (`items/*/REQUIREMENTS.md`, `CONTRACTS.md`, `items/*/PLAN.md`, `EXECUTE.md`, `PREFLIGHT.sh`, `EXECUTION-LOG.md`, `items/*/FAILURE.md`) are **never deleted by phase detection** — they're the executor's input, and a run must survive a lost session.

- **No `ROADMAP.md`** → run **Roadmap** (see `references/roadmap-phase.md`).
- **`ROADMAP.md` exists:**
  - If `$ARGUMENTS` names re-planning a specific item (e.g. "replan item 3"), treat it as an explicit override for the **Re-plan phase** (`references/replan-phase.md`), regardless of what else is true below — this is the only path that touches artifacts while `EXECUTION-LOG.md` shows execution has started.
  - If `$ARGUMENTS` names `refine` or `plan`, treat it as an explicit override for that phase, covering every item.
  - Before anything else, check that `ROADMAP.md`'s numbered items still match the `items/NN-<slug>/` directories on disk (same count, same order). If they don't — someone hand-edited one side — **stop and ask** rather than guessing which is authoritative.
  - **All items checked** → archive (see Archiving below) and stop.
  - **Any `items/NN-<slug>/FAILURE.md` exists** → the roadmap is halted on that item pending a human-approved re-plan. Report it (the item, its Goal, the one-line failure reason from FAILURE.md) and give the user both recovery commands from "Handoff commands". Do not re-run Refine/Plan/Execute over the rest of the roadmap while a FAILURE.md is outstanding.
  - **Once `EXECUTION-LOG.md` exists** (and no FAILURE.md is outstanding), don't re-run Refine or Plan — execution is underway or paused normally; re-running them over a live execution would invalidate the executor's position. If the user wants changes at this point that aren't a failure recovery, that's a fork for the executor to log, or an explicit re-plan request (handled above).
  - **Any non-`[quick]` item missing `items/NN-<slug>/REQUIREMENTS.md`, or `CONTRACTS.md` missing** → run **Refine** (`references/refine-phase.md`).
  - **Any item missing `items/NN-<slug>/PLAN.md`, or `EXECUTE.md` missing** → run **Plan** (`references/plan-phase.md`).
  - **Everything present, no FAILURE.md, no EXECUTION-LOG.md** → re-emit the EXECUTE.md pointer prompt.
  - **Everything present, EXECUTION-LOG.md exists, no FAILURE.md** → re-emit the EXECUTE.md pointer prompt with a one-line status pulled from the log's last entry.

- State which phase you're entering, for which roadmap item(s), and why, in one line, before proceeding. If the detected phase seems wrong for what the user asked, say so and confirm rather than guessing.

**Archiving** (once all items are checked): create `.plans/00_Archivr/` if it doesn't exist, then move the whole artifact directory into it — `mv .plans/<task-slug> .plans/00_Archivr/<task-slug>` (use `git mv` instead if the directory is tracked in git, e.g. `git ls-files --error-unmatch` succeeds on a file inside it). Tell the user it's archived to that path, and stop — don't redo work. (If the user wants to extend the build, they can move it back out, add items to `ROADMAP.md`, and re-invoke.)

---

## Handoff commands

Every message that ends a phase, or stops to wait for the user, ends with the exact text to paste next, in a fenced code block (a `>` blockquote doesn't copy cleanly). The user moves between cleared sessions, several plans and sometimes several machines, so a bare `/deep-plan` can pick up the wrong plan or phase.

| Stopped at | Next command |
|---|---|
| Any gate with files to review, same session | `Address my notes in <dir>` |
| Roadmap approved, after `/clear` | `/deep-plan refine <dir>` |
| Refine approved, after `/clear` | `/deep-plan plan <dir>` |
| Plan or re-plan approved, after `/clear` | the EXECUTE.md pointer prompt |
| Item failed, fix it in this session | `Resolve item <n> here: propose a fix for <dir>/items/NN-<slug>/FAILURE.md` |
| Item failed, re-plan it, after `/clear` | `/deep-plan replan item <n> in <dir>` |
| Preflight failed, same session | `Prerequisites are ready, re-run preflight for <dir>` |

- Fill in every placeholder; never show the user `<dir>` or `<n>`. Name the phase or item as well as the path.
- Use the absolute path. If the next step runs on another machine, use the path relative to the repo root and say which machine and folder to start in.
- Say whether to `/clear` first, outside the block. One command per block, so each can be pasted as is.
- At a gate, give both the notes command and the approve-and-continue command.
- **A plan saved to a branch (`Persist: branch` in EXECUTE.md) gets this pointer prompt instead**, everywhere the pointer prompt is called for, including later stages and after a re-plan. The reader may be in a different worktree, so it names the plan's branch and uses a repo-relative path. Fill in `<save-plan>` with the absolute path from `echo "$CLAUDE_SKILL_DIR/scripts/save-plan"`:

  ```
  The plan is saved on branch plans/<slug>. That branch only stores the plan: don't check it out. Do all the work in your current worktree, on its current branch. If .plans/<slug>/EXECUTE.md is missing, run `<save-plan> restore <slug>`. Then read .plans/<slug>/EXECUTE.md in full and follow its instructions exactly. Do not start until you've read the whole file.
  ```

  Outside the block, say which branch holds the plan.
- If the plan runs in several stages or on several machines, each stage's stop gives the pointer prompt for the next stage with the stage named, plus any step the user must do first, such as a push or pull.

---

## Load Reference Files When Relevant

Read these using the Bash tool (`cat "$CLAUDE_SKILL_DIR/references/<file>"`). Do not guess their contents — read them.

- **references/roadmap-phase.md** — load when: no `ROADMAP.md` found in the artifact directory, or `$ARGUMENTS` names phase "roadmap"
- **references/refine-phase.md** — load when: Refine is due, per the phase-detection rules above, or `$ARGUMENTS` names phase "refine"
- **references/plan-phase.md** (+ `references/model-selection.md`, then `references/plan-overview.md` once the plans are written, and `references/execute-template.md` on approval) — load when: Plan is due, per the phase-detection rules above, or `$ARGUMENTS` names phase "plan"
- **references/plan-overview.md** — also load when: the user asks for a summary or overview of a plan that already exists
- **references/replan-phase.md** (+ `refine-phase.md`, `plan-phase.md` and `plan-overview.md`, which its per-item mechanics reuse) — load when: `$ARGUMENTS` names re-planning a specific item, or a `FAILURE.md` is found and the user has just asked to act on it

---

## Rules

- **Never implement during Roadmap, Refine, or Plan.** No production code, no commits (the one exception is `scripts/save-plan`, which writes only the plan to its own branch, when the user chose it). Short illustrative snippets to clarify a concept are fine; anything that would be committed is not.
- **One phase per invocation.** Detect the phase, run only it, stop at its gate. The fresh-session boundary between phases is the point — don't chain phases in a single session, even for a one-item roadmap, and don't offer to. Because the next phase starts cleared, each phase writes everything it learned that the code can't re-derive into its artifact before the gate (Roadmap: the "Context gathered" block).
- **The planner reasons across the whole roadmap.** Refine and Plan each run once, with every item in view, precisely so cross-item dependencies get caught during planning rather than discovered mid-execution. Every dependency that crosses an item boundary goes through `CONTRACTS.md` — never left as an implicit assumption in one item's plan about another's output.
- **Keep the roadmap terse and high-level.** Items are a title plus a line of intent. No technical design in ROADMAP.md — that's deferred to Refine/Plan.
- **The artifacts are files, always.** This is the hard difference from `/plan`. If you find yourself about to dump a roadmap, requirements, or a plan inline, write the file instead. Batch artifacts persist — `items/*/REQUIREMENTS.md`, `CONTRACTS.md`, `items/*/PLAN.md`, `EXECUTE.md`, `EXECUTION-LOG.md`, and any `items/*/FAILURE.md` are never deleted by phase detection; they must survive a lost session.
- **User annotations are `//`-prefixed.** At every annotation round, re-read the file from disk and scan for `//` comment markers — that's where the user's notes are. Address each, then clear the marker.
- **Inline `//` annotations are a review channel, not the resolution mechanism.** They're for the user to mark up an artifact after reading it — they don't substitute for asking. The moment you hit an ambiguity, gap, or real decision point while producing any artifact, use `AskUserQuestion` right then, batching questions across items into as few calls as the tool allows. Don't write it into the file as an open item and wait for the user to notice it and annotate — that turns a one-round question into a wasted round-trip. Reserve `//` comments for what the user initiates unprompted: corrections, second thoughts, things you didn't think to ask.
- **A settled artifact goes straight to the gate — don't manufacture an annotation round.** The annotation cycle exists for when the user *wants* to mark something up; it is not a toll every artifact must pay. If you resolved every ambiguity via `AskUserQuestion` while producing the artifact and nothing is left unknown or `[OPEN]`, say so and offer both paths in the same breath: a review-and-annotate pass if they want changes, or approve as-is and `/clear` + re-invoke to move on.
- **Re-read the input artifact from disk** at the start of each phase and before each annotation round. The session is fresh and/or the user edited the file; your in-context copy is stale.
- **A finished plan is presented as an overview, in a fixed structure.** The user approves from the overview rather than from thousands of words of PLAN.md, so it shows every step by commit with the problem each commit solves, the choices they accept, the risky steps, and what they must provide. Follow `references/plan-overview.md`; don't improvise the format.
- **The "don't implement yet" guard is addressed outward**, to the user, not just to yourself. Say it explicitly at every gate.
- **The plan handed to Execute carries the decision and its reasoning, not the menu.** Option A/B framing is review scaffolding; collapse it at the gate so the executor reads one chosen path — but keep a short record of what was chosen, why, and what was considered-and-rejected with the reason. The *menu* is context rot once chosen; the *why-not* is signal.
- **Open decisions block the Execute handoff.** An `[OPEN]` Key Decision at the gate is treated like an unresolved Open Question — surfaced, asked, and never collapsed or handed off until settled.
- **Every plan leads with its Goal** — a one-sentence orientation of what the plan accomplishes, not a re-derivation of REQUIREMENTS.md.
- **The Reuse section makes the plan self-sufficient.** An implementer should never need to open a reference file, doc page, or search for an import path — everything concrete is distilled into Reuse. If you find yourself referencing something from an example file or doc without capturing it in Reuse, the plan is incomplete.
- **Every batch step names the requirements it serves.** Each step in a `PLAN.md` lists the requirement IDs (`R1`, `R2`, … from REQUIREMENTS.md) it serves, so coverage is checkable rather than assumed.
- **Plans don't pick models; they flag risk and pick an execution mode.** Execution runs on whichever model the user starts the session on — a cleared session can't switch itself, and model IDs drift. A step gets `High risk: <why>` only when a plausible implementation would be wrong *without anything failing* (`references/model-selection.md`). The planner sets it at plan time because a model out of its depth often can't tell; the runtime backstop is the failure flow. The run is never paused to change models — that wastes time and cache.
- **Every check must be able to fail.** A step's `Done when:` and a contract's `Verify` must fail if the behaviour they guard is absent — typecheck, lint, and presence greps pass on an empty implementation. Silent defects (a change that lands at one of two sites, an effect that never re-runs, a precedence claim that's false) pass every gate and are caught only by review, so plans exist to make review sharp: behavioural checks, `All sites:` commands, and tripwires.
- **External setup blocks execution; it is never discovered mid-run.** Anything only the user can provide (credentials, accounts, hand-placed assets, services) is captured in Refine as an External Prerequisite, turned in Plan into a read-only probe in `PREFLIGHT.sh`, and gated by the executor before item 1. A passing preflight is silent and runs once; a failing one is a wait for the user, not a FAILURE.md, and the executor never mocks around it.
- **Every item declares its commit shape.** Default is one commit per item; a `## Commits` section in `PLAN.md` only needs to say more when the item genuinely warrants splitting into multiple commits — name each one, what it contains, and the order they land in.
- **The Execute handoff is `EXECUTE.md` in the artifact directory — durable and resumable — not a `/tmp` file.** The executor may run for a long time across many items and must be able to resume after a lost session by re-reading ROADMAP.md, CONTRACTS.md, and EXECUTION-LOG.md from the same durable location.
- **The executor reviews every group's diff mechanically, in either mode.** `EXECUTE.md` groups `PLAN.md` steps — consecutive steps sharing a code surface — as the review unit. After each group the executor builds a diff file with `scripts/review-package`, which isolates that group's uncommitted changes from a pre-group snapshot and flags files outside the group's `Files:`, then reads the diff (not its memory of writing it) against the plan, runs each `Done when:`, and re-runs each `All sites:`. In solo mode it isn't independent of its own changes, so the checks are mechanical and the plan carries tripwires for where a plausible diff is wrong; in delegate mode the implementer is a sub-agent, so the review is independent by construction. The user can optionally close the gap with a fresh review session at Finish.
- **Exactly two execution modes, solo and delegate, chosen at the Plan gate.** The choice is written into `EXECUTE.md` (one `Mode:` line), so the pointer prompt never changes and switching later is a one-line edit. There is no mid-run model handoff.
- **A failure gets documented and halted, never guessed past.** When the executor can't resolve something within its protocol (gate won't pass after the fix-attempt bound, a fork would cross an Ask-first/Never boundary, state can't be reconciled), it writes `items/NN-<slug>/FAILURE.md` with the concrete facts — not a paraphrase — and stops. It does not retry indefinitely, does not decide across a hard boundary on its own judgment, and does not touch later items while an earlier one is halted.
- **Resuming after a failure is the user's explicit choice between two paths, never automatic.** After reading `FAILURE.md` the user says either *resolve here* (same session: the executor proposes a fix, waits for approval, applies it, logs `RESOLVED`, deletes `FAILURE.md`, continues — `EXECUTE.md`'s "Resolve in session") or *re-plan item N* (`/clear`, then `references/replan-phase.md`: Refine/Plan for that item with the full roadmap in view, downstream patching, approval, then the pointer prompt again). A bare "keep going" is not sufficient: the whole point of halting is that a human decides whether the plan or just the code needs to change. If the fix would change the plan, a contract, or a Boundary, resolve-in-session is not available — it must be a re-plan.
- **Don't resolve Open Questions by guessing** — surface them and ask via `AskUserQuestion` in the phase where you hit them. Every phase can produce a genuine decision point; every phase should ask directly when it does.
- Keep artifacts honest: a shorter accurate document beats a longer speculative one. Don't invent uncertainty where none exists, and don't pad the Todo list or the roadmap.
