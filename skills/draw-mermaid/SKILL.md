---
name: draw-mermaid
description: 'Draw a mermaid diagram from a natural-language intent and return source verified to parse with a vendored mermaid.js. Use when a mermaid diagram must be free of syntax errors, usually from another skill through a subagent. Triggers include "syntax-checked mermaid", "mermaidで図を描いて構文チェックまでして".'
---

# Draw Mermaid

## Overview

Take a **natural-language intent** for a diagram, author it as **mermaid**, and return a mermaid source that is **guaranteed to pass `mermaid.parse()`** with no syntax errors. Authoring and syntax repair both happen inside this skill; the caller only supplies the intent and receives a validated diagram.

The syntax check is not a heuristic: the mermaid is parsed by a real, **version-pinned mermaid.js (11.16.0)** vendored into this skill (`vendor/mermaid.min.js`), loaded in a real browser via **playwright-cli**, and run through `mermaid.parse()`. Validation is **deterministic** and needs no network once npx has cached `@playwright/cli` — no CDN, no external service, no `mmdc`, no `package.json`.

This skill does NOT decide *what* the diagram means (the caller passes the intent), does NOT render an image (that is `mermaid-to-svg`) or upload anything (that is `gh --attach` or `github-attachment-upload`), and does NOT embed the result anywhere.

## When to Use

- Another skill (e.g. `plan-to-issue`, `create-pr`) needs to author a mermaid diagram and wants a guarantee that the mermaid parses before it is shown, embedded, or handed to `mermaid-to-svg`.
- An agent is about to write mermaid and wants it verified against a real parser rather than trusting the model's output.

## Do Not Use When

- The caller already has a mermaid source they only want *imaged* — that is `mermaid-to-svg` (then `gh --attach` or `github-attachment-upload` to publish it).
- No mermaid is needed at all (plain prose is enough).
- The environment has no `node`/`npx` — see the failure contract below.

## Contract (input / output)

**Input** (provided by the caller, e.g. in the subagent prompt):

- `intent`: a natural-language description of what the diagram should convey (the components/relationships/flow/states to show). Required.
- `diagram_type` *(optional)*: a hint such as `flowchart`, `sequenceDiagram`, `stateDiagram-v2`, `erDiagram`. If omitted, pick the type that best conveys the intent.

**Output** (when run as a subagent, the final message MUST be exactly this — no prose around it):

- Success: the **validated mermaid source only** — the raw mermaid text, with no ` ```mermaid ` fence and no surrounding commentary.
- Failure: `FAILED: <one-line reason and, if applicable, a remediation hint>`.

Never return an unvalidated diagram as if it were validated; if it does not parse after the repair budget is exhausted, return `FAILED:` with the last parse error.

## Process

1. **Author the mermaid** — from `intent`, write a high-level mermaid diagram. Pick the diagram type (`flowchart`, `sequenceDiagram`, `stateDiagram-v2`, `erDiagram`, …) that best conveys the structure; honor `diagram_type` if given. Keep it for human comprehension, not implementation detail.

2. **Validate it** — write the mermaid to a temporary file and run the bundled script (`scripts/validate.sh`, next to this `SKILL.md`):

   ```bash
   bash "<skill-dir>/scripts/validate.sh" "<path>/diagram.mmd"
   ```

   One run starts a local server, opens the validator in a browser of its own, parses the mermaid, and cleans up, so parallel runs do not collide.

   | Exit code | Meaning | Next |
   |---|---|---|
   | 0 | The mermaid parses | Go to step 4 |
   | 1 | Parse error, printed with its line and what the parser expected | Go to step 3 |
   | 2 | The check could not run (no `node`/`npx`, `@playwright/cli` not fetchable, …); the reason is on stderr | Return `FAILED: could not validate the mermaid (<reason>)` |

3. **Repair loop (budget: 3 revisions)** — fix the mermaid according to the error and run step 2 again. After **3 failed revisions**, return `FAILED: mermaid did not parse after 3 revisions — <last parse error>`.

4. **Return** — output the validated mermaid source as the entire final message (raw mermaid, no fence), or `FAILED: <reason>`.

## Notes for Callers

- Invoke through a subagent and treat its final message as the return value: a validated mermaid source, or `FAILED: ...`.
- The returned mermaid is the **canonical structure record** — preserve it (e.g. in a collapsed `<details>` block) and pass it to `mermaid-to-svg` when an image is wanted. `draw-mermaid` produces the diagram; `mermaid-to-svg` hand-draws it as an SVG file; `gh --attach` (or `github-attachment-upload`, for an existing issue/PR) publishes that file.
- Validation is pinned to mermaid **11.16.0**. A diagram that parses here is guaranteed against that grammar; features newer than 11.16.0 are not recognized.
- To bump the vendored mermaid version, replace `vendor/mermaid.min.js` with a newer pinned build and update the version noted in this file.

## Final Checklist

- [ ] Input `intent` was present; a diagram type was chosen (or `diagram_type` honored).
- [ ] The mermaid was validated with `scripts/validate.sh` (exit code 0).
- [ ] On a parse error, the mermaid was revised and re-validated, within the 3-revision budget.
- [ ] Returned exactly the validated mermaid source (success) or `FAILED: <reason>` (failure) — nothing else, no ` ```mermaid ` fence.
