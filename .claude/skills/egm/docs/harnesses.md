<!--
Copyright 2026 Google LLC.
SPDX-License-Identifier: Apache-2.0
Modified: kept only the Delegation, Question Gates and Artifact Directory sections; marked Claude Code named personas unavailable for plain skills.
-->

# Harnesses

EGM is one set of skills and personas. Each harness maps the skills' generic
instructions to its own tools as described below.

## Delegation

Skills say "spawn a subagent" and name a persona. Each harness maps that
phrase to its own tool:

| Harness | Subagent tool | Named personas | Nesting |
| --- | --- | --- | --- |
| Antigravity CLI (`agy`) | `invoke_subagent` | Yes | EGM plugin personas require direct dispatch |
| Claude Code | Agent (Task) tool | No (plain skills register none; use general-purpose) | Up to 3 levels by default |
| Claude Cowork | Cowork subagents | Yes | Subagents run inside Cowork |
| Codex | Native spawn/wait tools; inspect the available schema | No | Detect at runtime; direct dispatch fallback |
| ChatGPT | Native spawn/wait tools when exposed by the current Work session | No | Detect at runtime; direct dispatch fallback |
| omp | `task` tool | Yes | Yes |
| Muse | Native subagents; inspect the available schema | Named spawn rejected in 1.4.14; general-purpose fallback verified | Detect at runtime; direct dispatch fallback |

Where a harness has no named persona, the skill spawns a general-purpose
subagent and tells it to read `agents/<file>.md` first. If a harness cannot
nest subagents, use direct dispatch instead of the synthesizer.

A Goldfish review needs a fresh context. If a harness has no subagent tool,
the review skills stop instead of running in the same context. Check actual
tool availability rather than inferring it from the product name. This applies
to standalone Antigravity IDE and to ChatGPT modes that do not expose native
fresh-context delegation.

Fresh conversation context does not mean that the host omits its instruction
files. Codex's `fork_context: false` and `fork_turns: "none"` isolate parent
turns; they do not establish that project or user instructions are excluded.
Keep stable workspace conventions in instruction files. State review
assumptions that the Goldfish must challenge as explicit review criteria.

## Question Gates

Skills say "ask one question and wait for the answer". Where a harness has a
structured question tool, the skill uses it; otherwise it asks in plain chat.
Some harnesses run every tool call in one model response as a batch. On such
a harness, a question tool called with other tools, or with more than one
question (`len(questions) > 1`), may not pause for the user. Finish file reads
and writes in an earlier step, then call the question tool alone with one
question.

## Artifact Directory

Skills write briefs, drafts, and reports to the working directory, or to the
harness's artifact directory if it has one. In Claude Code, Claude Cowork,
Codex, and ChatGPT, you can name another folder. Add this line to your prompt,
or to an agent instructions file that your harness loads (`CLAUDE.md` or
`AGENTS.md`, in the project or at user level):

```text
EGM artifact directory: .dev/docs
```

A relative path is relative to the working directory. If a path set in an
instructions file resolves outside the working directory, after following
symbolic links, EGM asks you to confirm it before creating the folder or
writing there. If you decline or no one can confirm, as in a headless run, the
files go to the working directory. The answer isn't saved, so a new session
asks again. A path in your prompt needs no confirmation. Design docs and other
project files do not move. Claude Code reads a project `AGENTS.md` only when
the project has no `CLAUDE.md`.

Commit approved specifications in `docs/designs/` and project rules in
`AGENTS.md`. Teammates and agents then use the same committed files. Add
`.dev/docs` to `.gitignore` only to keep scratch drafts out of git before
approval.
