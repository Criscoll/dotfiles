## Execution mode and risk flags

Execution runs end to end on **one session, on whichever model the user starts it on.** Plans don't name models or tiers — IDs drift and differ per harness, and a cleared session can't switch itself. The run never pauses to change models: that costs the user time and re-warms the cache for little gain. Two things shape the run instead: the **execution mode** and the **`High risk:` flag**.

### Execution mode (chosen at the Plan gate)

Ask via `AskUserQuestion` at the gate, recommend one, and write the answer into `EXECUTE.md` as `Mode: solo` or `Mode: delegate`.

| Mode | Who implements | Choose when |
| --- | --- | --- |
| **solo** | The executor, itself, in its own session | Small/medium roadmaps, tightly coupled items, or when one continuous context helps more than it costs. Simplest; the default recommendation. |
| **delegate** | One sub-agent per review group; the executor orchestrates and reviews each diff itself | Large roadmaps where the executor's context would bloat, many independent groups, or when independent review of every group matters. |

In delegate mode the sub-agents use the executor's own model by default. The executor may drop a group to a lighter model only when the group is plainly mechanical (renames, boilerplate, config, copy changes), has no `High risk:` step, and doesn't produce a contract. Never go lighter on anything else — a cheaper model that fails costs more than it saves.

### The `High risk:` flag

A step is flagged only when a plausible implementation would be wrong *without anything failing*:

- subtle algorithmic, concurrency, or security logic;
- a step whose mistake would still pass its `Done when:` and the item gate;
- debugging-heavy work where the fix isn't evident from the brief;
- a step that produces a contract other items consume, when the shape is non-obvious (a wrong contract is expensive to unwind downstream).

Write it as one line under the step heading: `High risk: <why>`. No line means normal risk. Don't flag a step because it is large or tedious — flag it because it is *hard to get right and hard to notice when wrong*.

**The planner sets the flag, at plan time.** A model that is out of its depth often can't tell, so runtime self-assessment is not the mechanism. The runtime backstop is the failure flow: a gate that won't pass writes `FAILURE.md`, and the user either resolves it in-session or re-plans.

### What a flag does at execution (no pause either way)

- **solo:** the executor gives the flagged step's diff a closer second read in review, and checks the flag's reason explicitly against the diff. Add a tripwire for it in `EXECUTE.md` whenever the reason implies one.
- **delegate:** the flagged group always runs on the executor's own model (never lighter), and the sub-agent's brief quotes the flag's reason so it knows where the trap is.

Flags are cheap now, but still keep them honest: a flag on everything is a flag on nothing.
