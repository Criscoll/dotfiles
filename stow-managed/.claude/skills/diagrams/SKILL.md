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

## 3. Write the source

Put sources in `./diagrams/` under the current working directory (create it if
needed), named for the content: `diagrams/auth-flow.mmd`,
`diagrams/vps-architecture.d2`. Why there: Paseo's file pane can only open
files inside the workspace, and keeping source next to its renders makes
re-editing obvious. If a file with that name exists, you're editing that
diagram, so read it first rather than overwriting it.

Read the syntax reference for the tool before writing; both languages have
traps that fail at parse time (see the references section).

Keep diagrams readable: under about 15–20 nodes per view, short labels, and
split big systems into several diagrams rather than one dense one.

## 4. Render, then look at it

```bash
"$CLAUDE_SKILL_DIR/scripts/render" diagrams/auth-flow.mmd
"$CLAUDE_SKILL_DIR/scripts/render" diagrams/vps-architecture.d2
```

It writes `<name>.svg` and `<name>.png` next to the source and prints both
paths. On a syntax error it prints the renderer's message with line numbers
and exits non-zero: fix the source and re-run until it renders.

Then **Read the PNG** with the Read tool. This does two jobs:
- You check it. A diagram that parses can still be wrong: overlapping labels,
  a missing edge, unreadable layout. Fix and re-render before showing it.
- In Paseo, the Read tool-call row gets an "open file" button that opens the
  image in the file pane. That's the user's one-tap preview (chat messages
  can't display local images).

Options:
- d2 `--layout elk`: if the default (dagre) layout looks tangled, cramped or
  has crossing edges, re-render with elk and keep whichever reads better.
  Nested containers usually come out tidier under elk.
- d2 `--theme <id>` (`d2 themes` lists them; 200 is dark) and `--sketch`.
- mermaid `--theme default|neutral|dark|forest`.

## 5. Tell the user

Give the source path and the PNG/SVG paths in one or two lines. Check
`echo "${PASEO_AGENT_ID:-}"`: if it's non-empty the session is in Paseo, so
add "tap the open-file button on the Read row above to view it". Outside
Paseo, the paths are enough. If they
want it in markdown, paste the mermaid source into a ```mermaid fence, or embed
the SVG.

## Load reference files when relevant

Read these with `cat "$CLAUDE_SKILL_DIR/references/<file>"` before writing
source in that language. Don't write from memory; the references hold the
syntax gotchas that cost render-fix loops.

- **references/d2.md** — load when: writing or editing a `.d2` file.
- **references/mermaid.md** — load when: writing or editing a `.mmd` file or a mermaid code fence.
