---
name: image-read
description: >-
  Decide how to read an image: look at it directly if your own model is
  multimodal, and reach for ocr-read (bulk/offline text extraction) or
  vision-read (second-opinion visual analysis by another model) only when that
  adds something. Auto-invoke when given any image file (.png, .jpg, .jpeg,
  .gif, .webp, .bmp, .tiff) or phrases like "read this image", "look at this
  screenshot", "what does this image say", "extract text from image", "analyze
  this image", "OCR".
---

Reading an image is a judgement call, not a fixed routing table. Start with the
cheapest path that can actually answer the question — usually your own eyes.

## Step 1 — Can you see images yourself?

Most current models are multimodal. If you are, open the image directly (in
Claude Code, the `Read` tool on the image path returns it visually). This skips
a subprocess, a model download, and an API call, and it keeps the full image in
your context so you can reason about it alongside the task.

To tell whether you can: you are multimodal if your model is a current
Claude, GPT-4o/5-class, or Gemini-class model, or if your harness advertises
image input. If unsure, try opening one image — a text-only model or harness
will error or return nothing useful, and that is your answer. Don't run OCR or
`vision-read` "just in case" before trying.

## Step 2 — Add a tool only when it earns its keep

| Situation | Do this |
|---|---|
| You can see images, one or a few images | Read them directly |
| You can see images, but you need *exact* text (IDs, numbers, code, long logs) | Read directly, then cross-check with `ocr-read` — OCR is literal, vision can misread a digit |
| You can see images, but there are many images or a long text-heavy document | `ocr-read` in bulk to get all the text out, then view only the images where layout or figures matter |
| You cannot see images, text is what you need | `ocr-read` |
| You cannot see images, visual understanding needed (charts, UI, diagrams) | `vision-read` |
| You can see images but want an independent second read of a hard image | `vision-read --model opus` (or another model) |

OCR is useful at scale: pulling every word out of a big batch of pages is
cheap and fast, and the text is then greppable. It is the wrong tool for
meaning that lives in layout, colour, or spatial relationships — look at those
yourself.

If `ocr-read` output is garbled or loses structure, fall back to looking at
the image directly (or `vision-read` if you can't).

## PDFs

PDFs are not images, but the same judgement applies:

- Text-based PDF → `pdfparse` (see the `pdf-parse` skill). Fast and exact.
- Large scanned PDF → get all the text out in one pass with `pdfparse --ocr`,
  rather than viewing hundreds of pages one at a time. Then look directly at the
  specific pages where figures, tables or layout matter.
- Short scanned PDF, or you only need one page → render/view the page directly.

## Script check

Both scripts live in `~/bin/agent_scripts/`, deliberately not on `$PATH`.
Check only when you actually need one:

```bash
ls ~/bin/agent_scripts/ocr-read ~/bin/agent_scripts/vision-read
```

If missing, stow from the dotfiles repo hasn't been run.

## `ocr-read` — offline text extraction

```bash
~/bin/agent_scripts/ocr-read screenshot.png
~/bin/agent_scripts/ocr-read form.jpg --lang en,fr
```

First run downloads EasyOCR models (~150MB, 1–2 minutes) to `~/.EasyOCR/`;
later runs are fast. Output is plain text, one line per detected block. No API
calls, no cost.

## `vision-read` — LLM visual analysis via another model

```bash
~/bin/agent_scripts/vision-read diagram.png 'extract all data points and values'
~/bin/agent_scripts/vision-read complex.png --model opus 'explain the architecture'
```

Default model is `openrouter/moonshotai/kimi-k2.6`; needs pi installed with a
valid API key. Mainly for agents that can't see images; for a multimodal agent
it is a second opinion, not a prerequisite.

For visual-bug inspection, compose with `browser-screenshot`, then view the
resulting file (directly if you can, via `vision-read` if not).

## Not for

- Fetching an image from a URL — use `webcrawl` to get the file first.
