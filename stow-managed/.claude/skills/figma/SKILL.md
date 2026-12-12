---
name: figma
description: >-
  Reference for reading an existing Figma design via the REST API wrapper scripts
  (design spec, render, assets, styles) so it can be rebuilt as production code.
  Explicit invocation only — the model does not auto-select it. Trigger phrases:
  "/figma", "figma link", "implement this figma", "figma.com/design".
disable-model-invocation: true
---

Reference only: this skill documents the scripts; it does not run a build workflow. Scripts are harness-agnostic (stdlib Python via `uv run --script`) and read-only against Figma.

## Setup

Export `FIGMA_TOKEN` (personal access token, scope: File content read-only) in `~/.zshrc.local`. Non-interactive shells don't source that file, so load it first: `set -a; source ~/.zshrc.local; set +a`. Never print the token. Missing token: setup hint, exit 2.

## Scripts

All take a Figma URL (with `?node-id=`; `1-2` is converted to `1:2`). Dir: `~/.claude/skills/figma/scripts/`.

| Script | Does | Output |
|---|---|---|
| `figma-get <url> [--depth N] [--limit N] [--raw-only]` | Trimmed design spec tree: layout, size/position (relative to parent), typography, fills/strokes/effects/radius, components, style refs, text, image refs, plus an Assets list | Tree on stdout; first line `# raw JSON: <path>` |
| `figma-render <url> [--scale N] [--format png\|svg] [--out DIR]` | Renders the node (default png, scale 2) | Absolute file path |
| `figma-assets <url> [--out DIR] [--format svg\|png] [--scale N]` | Exports image fills (original resolution) and vector/icon nodes | `path \| node-id \| name \| WxH` per line |
| `figma-styles <url or file-key>` | Published styles, then local variables | Flat lines; variables need Enterprise (note printed, exit 0) |

`--limit N` truncates output to N chars (0 = full). No node-id on `figma-get` fetches the whole file at depth 2; link a frame for a real spec.

## Workflow

1. `figma-render` the frame and view the PNG — the spec alone misses overall look and hierarchy.
2. `figma-get` for exact values; grep the raw JSON path for anything trimmed.
3. `figma-assets` for images and icons the code needs.
4. `figma-styles` for named colours/text styles/tokens.

## Limits

- REST rate limits are seat-based; 429s auto-wait (capped), otherwise retry later.
- Variables are Enterprise-only.
- No Code Connect and no writing to the canvas — those need the Figma MCP, which this skill deliberately avoids.
