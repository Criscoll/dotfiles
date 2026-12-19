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

Each step below costs Tier 1 quota, which can be a handful of calls per month (see Limits). Run each once and
cache the output before moving on.

1. `figma-render` the frame and view the PNG — the spec alone misses overall look and hierarchy.
2. `figma-get` for exact values; grep the raw JSON path for anything trimmed.
3. `figma-assets` for images and icons the code needs.
4. `figma-styles` for named colours/text styles/tokens.

## Limits

- **Rate limits can make the API a scarce, monthly resource, so budget calls before you start.** Since 2025-11-17
  (developers.figma.com/docs/rest-api/rate-limits), `figma-get` (file nodes) and `figma-render`/`figma-assets`
  (images) are **Tier 1**. Limits depend on the token owner's seat *and* the plan the file lives in:
  - View/Collab seat: up to ~20 calls/month (Figma says it may be lower, e.g. 6, or even 2).
  - Full/Dev seat on a paid plan: per-minute (10–20/min).
  - **File in a free Starter plan: ~6 calls/month to that file, whatever token you use** (even a Full seat
    elsewhere, or the owner's own token), so swapping in the owner's PAT doesn't help for free-plan files.
  Limits are scoped per user + per plan for PATs; tier 2/3 endpoints (comments, metadata) are per-minute.
- A 429's `Retry-After` can be days (seen: 398546s ≈ 4.6 days). The script caps its auto-wait at 60s and exits,
  so don't retry in a loop: the quota won't return within the session. `X-Figma-Rate-Limit-Type: low` on the 429
  means a View/Collab-class limit; `X-Figma-Plan-Tier` names the file's plan.
- Endpoints have separate buckets in practice: `figma-render` succeeded right after `figma-get` returned 429, so
  try the render before concluding the design is unreachable.
- How to cope when calls are scarce:
  1. **Cache everything you fetch** into durable storage (not `/tmp`): `figma-get` prints `# raw JSON: <path>`.
     Copy that JSON, the renders and the assets next to the work. One nodes JSON contains all text, fonts (check
     `styleOverrideTable`, since per-character fonts hide there), colours and links, so you rarely need a second fetch.
  2. **Fetch once, when the design is frozen.** If the designer is still iterating, don't spend calls tracking it.
  3. **Fall back to manual exports**, which are unlimited in the Figma app: the user exports the frame as PNG at 2x,
     or provides a static `.zip` export of the project. Visual values then come from the image, not the API.
  4. Batch: one `figma-assets`/render call per frame rather than per node.
  5. Raising the limit means a Full/Dev seat **and** the file on a paid plan (moving it out of Starter).
- Variables are Enterprise-only.
- No Code Connect and no writing to the canvas — those need the Figma MCP, which this skill deliberately avoids.
