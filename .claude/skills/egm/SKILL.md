---
name: egm
description: >-
  Index and shared resources for the Elephant-Goldfish Model (EGM) skills:
  design documents written with full context (the Elephant) and reviewed by
  fresh-context subagents (the Goldfish). Use when the user says "egm" or asks
  which EGM skill to run. The egm-* skills read their reviewer personas,
  document standards and harness guides from this folder.
license: Apache-2.0
disable-model-invocation: true
---

<!-- Source: https://github.com/google/elephant-goldfish-model (pinned at 239a763, 2026-12-11, Apache-2.0). This index is local; the bundled files below are copied from upstream, with changes listed in UPSTREAM.md. -->

# Elephant-Goldfish Model (EGM)

EGM splits design work between two memory models:

*   **The Elephant** is the main conversation. It holds the full context,
    drafts the document and resolves findings.
*   **The Goldfish** are reviewer subagents started in a fresh context. They
    see only the document and the standard they were given, so they catch
    what the Elephant assumes without saying.

## Which skill to run

| Skill | Use it to |
| --- | --- |
| `egm-brainstorm` | Turn a rough idea into a concepts brief through questions and a Goldfish review |
| `egm-draft` | Write a design doc section by section from the brief or notes |
| `egm-review` | Run the staged Goldfish review of a design doc (zoom out, comprehension, critique, readiness) |
| `egm-review-loop` | Run one multi-reviewer pass against a standard and apply approved fixes |
| `egm-resolve` | Work through a review report: fix, defend or negotiate each finding |
| `egm-lite` | Small changes, refactors and bug fixes without a full design doc |
| `egm-bootstrap` | Write `README.md` interface contracts across a directory tree |
| `egm-drift-report` | Check design docs or READMEs against the code they describe |

The full feature flow is `egm-brainstorm`, then `egm-draft`, then `egm-review`.
`egm-review` runs `egm-review-loop` and `egm-resolve` itself during its
stages, so they rarely need to be started by hand.

All EGM skills are user-invoked. To run one from inside another, read its
`SKILL.md` and follow it in the same thread.

## What lives in this folder

This folder is `<plugin-root>` for every `egm-*` skill. They sit next to it,
so from any of them it is `../egm/`.

*   `agents/`: the ten reviewer and orchestrator personas. A file's
    frontmatter `name` (for example `egm-zoom-out`) is the role the skills
    ask for. These are prompts for subagents, not registered agent types.
*   `resources/execution_instructions.md`: path, delegation and review rules
    shared by the skills.
*   `resources/document_standards/`: the standards reviewers audit against.
*   `docs/claude.md`, `docs/codex.md`, `docs/harnesses.md`: how to run the
    skills in each host.

Copyright 2026 Google LLC, licensed under Apache-2.0 (see `LICENSE`).
