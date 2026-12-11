<!--
Copyright 2026 Google LLC.
SPDX-License-Identifier: Apache-2.0
Modified: rewritten for EGM installed as plain skills instead of the Claude Code plugin.
-->

# Claude Code integration

These EGM skills are installed as plain skill folders, not as the `egm`
plugin. There is no `${CLAUDE_PLUGIN_ROOT}` and no registered `egm:` agent
types. The bundled `agents/`, `resources/` and `docs/` live in the sibling
`egm` skill folder; resolve them as
[execution instructions](../resources/execution_instructions.md) describe.

## Invocation

Start messages with `/egm-brainstorm`, `/egm-draft` or `/egm-review`.
Skills keep `disable-model-invocation: true`, so the `Skill` tool refuses
them. To run another EGM skill (for example `egm-review-loop` or
`egm-resolve` during review Stages 7 and 9), read its `SKILL.md` and follow
it in the same thread. Keep drafting and orchestration in the main context.

Claude Code has no artifact comments. To request draft revisions, edit
`design_draft.md` directly or add `<!-- -->` comments in it, or give the
notes in chat; the model reads the draft again before each revision.

## Artifacts

Write briefs, drafts and reports to the user's working directory. The
per-session scratchpad is not the artifact directory: it belongs to one
session, and the deliverables must outlive it.

If the user's prompt or agent instructions file (`CLAUDE.md` or `AGENTS.md`)
has a line `EGM artifact directory: <path>`, write them to that folder
instead. Resolve a relative path against the working directory. If a path
from an instructions file resolves outside the working directory, after
following symbolic links, ask the user to confirm it before creating the
folder or writing there. If they decline or no one can confirm, use the
working directory and say why. Create the folder if it does not exist.

## Reviewers

Spawn each Goldfish with the Agent tool as a new general-purpose subagent.
Do not fork the conversation or resume a previous reviewer. Tell it to read
its persona file first, and pass absolute paths to the persona, the
standard, the target document and any explicitly supplied Goldfish context.
Do not copy parent deliberation into the task.

State the reviewer's limits in its task, because no adapter enforces them
here: it may only read files (Read, Grep, Glob), must not edit files or run
shell commands, and must report a persona or standard it cannot read
instead of reviewing without it. A synthesizer may also spawn reviewers and
write the one report its task names. A bootstrap orchestrator may also run
local discovery commands and write documentation.

Reviewers cannot open URLs. Do not pass documentation URLs in
`GoldfishContext`: save the page as a file in the workspace and pass that
path.

A general-purpose subagent starts without the parent conversation, but it
still loads user and project instruction files (`CLAUDE.md`). Treat
instruction-file exclusion as absent. State review assumptions that the
Goldfish must challenge as explicit review criteria.

## Nesting and stage order

In Claude Code, a synthesizer subagent may spawn reviewers, or the main
context may dispatch reviewers directly. In both cases the main context
collects findings and writes the report.

Keep review stages 5, 6, 7, 8 and 9 sequential. Parallelize only reviewers
within the current stage. Wait for every reviewer in that stage, write its
report, and complete required remediation before dispatching the next
stage. Uninterrupted mode skips human checkpoints, not these stage
dependencies.

## Permissions

Personas and standards live in the skills folder, outside the project.
Approve those reads through Claude Code's normal permission prompts. For
headless runs, grant read access to the `egm` skill folder only, and keep
write access limited to the project, the output directory and the session's
scratch directory. A reviewer that cannot read its persona or standard must
report the limitation and stop; it has not reviewed.
