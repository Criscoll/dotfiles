---
name: diagrams
description: >-
  Draw diagrams as code with d2 or mermaid, render them to SVG + PNG, and show
  them to the user (including in a Paseo session). Picks the right tool per
  diagram type and checks the renderers are installed first. Auto-invoke
  BEFORE drawing, sketching or visualising any architecture, flow, sequence,
  ER/schema, state machine, class, network, timeline, Gantt or mind map, or
  when editing any .d2 or .mmd file or a mermaid code block. Trigger phrases:
  "diagram", "draw a diagram", "draw this", "visualise the architecture",
  "flowchart", "sequence diagram", "ER diagram", "entity relationship",
  "state machine", "class diagram", "architecture diagram", "system design
  diagram", "network diagram", "gantt", "timeline", "mind map", "d2",
  "mermaid", ".mmd", "mmdc", "show me a picture of", "draw.io", "drawio".
---

Write diagram source as text, render it with `scripts/render`, look at the
result yourself, then point the user at it. Diagrams-as-code are diffable and
re-editable, so the source file is the real artifact and the images are just
its views.

## 1. Check the renderer is installed

```bash
"$CLAUDE_SKILL_DIR/scripts/check-deps" d2        # or: mermaid | all
```

If it prints `MISSING`, stop and give the user the install command it
printed. Don't install it yourself: these are global installs the user
manages. Don't switch to the other tool just because one is missing unless
the user agrees, because the tool choice below is about which one draws that
diagram type well.

## 2. Pick the tool

| Diagram | Tool | Why |
|---|---|---|
| Architecture, system design, infra/network, nested containers, anything "boxes and arrows" with groups | **d2** | Real containers, many shapes (cylinder, queue, cloud, person, sql-table), ELK layout, themes; looks far better than mermaid flowcharts once nesting appears |
| DB schema / tables with columns | **d2** `sql-table` (or mermaid `erDiagram` if cardinality notation matters) | |
| Sequence | **mermaid** `sequenceDiagram` | Mature activations, alt/loop/par blocks, autonumber. d2 has `shape: sequence-diagram` but it's thinner |
| Gantt, timeline, git graph, mind map, pie, quadrant, sankey, xychart, user journey, state, class, ER | **mermaid** | d2 has no equivalent for most of these |
| Small flowchart the user will paste into GitHub/Obsidian markdown | **mermaid** | Both render mermaid code fences natively; no image needed |
| Hand-editable diagram in a GUI (draw.io) | **not set up yet** | Tell the user draw.io isn't installed for this skill; offer d2 instead |

If the user names a tool, use it.

## 3. Design, then write the source

Before writing code, decide the **single question** the diagram answers and its
**zoom level** (Context, Container, Component, Deployment, or runtime flow).
Keep only what answers that question — under about 15–20 nodes per view — and
split large systems into multiple diagrams rather than one dense canvas. When a
topic needs both static structure and runtime request order, produce a pair
(`d2` architecture + `mermaid` sequence) instead of cramming both into one view.

For architecture, system, infra, or multi-component diagrams, read
`references/design-principles.md` before drafting. Read the syntax reference
for the chosen tool too; both languages have traps that fail at parse time (see
the references section).

Put sources in `./diagrams/` under the current working directory (create it if
needed), named for the content: `diagrams/auth-flow.mmd`,
`diagrams/vps-architecture.d2`. Why there: Paseo's file pane can only open
files inside the workspace, and keeping source next to its renders makes
re-editing obvious. If a file with that name exists, you're editing that
diagram, so read it first rather than overwriting it.

## 4. Render, then look at it

```bash
"$CLAUDE_SKILL_DIR/scripts/render" diagrams/auth-flow.mmd
"$CLAUDE_SKILL_DIR/scripts/render" diagrams/vps-architecture.d2
```

It writes `<name>.svg` and `<name>.png` next to the source and prints both
paths. On a syntax error it prints the renderer's message with line numbers
and exits non-zero: fix the source and re-run until it renders.

Then **Read the PNG** with the Read tool and review it against the checklist
below — a diagram that parses can still be unreadable or misleading. Fix and
re-render before showing it:
  1. **Scope & title:** clear title/scope, single abstraction level, stands alone without prose.
  2. **Arrows:** directional (avoid ambiguous `<->`), labelled with specific verbs (+ protocol across process boundaries).
  3. **Visual semantics:** shapes/colours/line styles map 1:1 to meaning (no decorative styling; legend included if >2 styles).
  4. **Layout:** consistent reading direction, minimal edge crossings, no overlapping or clipped labels.
  5. **Boundaries:** nothing placed inside a container/network it doesn't actually live in.

Options:
- d2 `--layout elk`: if the default (dagre) layout looks tangled, cramped or
  has crossing edges, re-render with elk and keep whichever reads better.
  Nested containers usually come out tidier under elk.
- d2 `--theme <id>` (`d2 themes` lists them; 200 is dark) and `--sketch`.
- mermaid `--theme default|neutral|dark|forest`.

## 5. Tell the user

Do both of these in your reply, because you can't tell whether the user is
reading it somewhere that renders images or in a plain terminal:

1. **Embed the PNG inline** with markdown image syntax, using the path relative
   to the working directory: `![Auth flow](diagrams/auth-flow.png)`. Paseo
   chat renders it, and tapping it opens a zoomable viewer. A plain link only
   opens a file tab, and reading the PNG yourself doesn't show it to the user.
2. **Print the absolute paths** of the PNG and the source, taken from
   `realpath`, as inline code so they can be copied from a terminal:

   ```bash
   realpath diagrams/auth-flow.png diagrams/auth-flow.d2
   ```

If they want it in markdown of their own, paste the mermaid source into a
```mermaid fence, or embed the SVG.

## Load reference files when relevant

Read these with `cat "$CLAUDE_SKILL_DIR/references/<file>"` before writing
source in that language. Don't write from memory; the references hold the
syntax gotchas that cost render-fix loops.

- **references/design-principles.md** — load when: designing a new architecture, system, infra, or multi-component diagram (skip for trivial <5-node sketches or syntax-only edits).
- **references/d2.md** — load when: writing or editing a `.d2` file.
- **references/mermaid.md** — load when: writing or editing a `.mmd` file or a mermaid code fence.
