---
name: caffeinate
description: 'Keep this Mac awake in the background for a set time, check how long is left, or let it sleep again. Use when asked to "caffeinate", "keep my Mac awake", "don''t let my laptop sleep", "stay awake for 12 hours", "is caffeinate running", or "stop caffeinate". macOS only.'
argument-hint: "[duration | status | stop]"
allowed-tools: Bash
---

# Caffeinate

Run `scripts/keep-awake.sh`, which sits next to this file
(`${CLAUDE_SKILL_DIR}/scripts/keep-awake.sh` in Claude Code):

| Request | Command |
|---|---|
| Keep awake, no duration given | `keep-awake.sh start` (12 hours) |
| Keep awake for a duration | `keep-awake.sh start 8h` or `start 90m` |
| Keep the display on too | `keep-awake.sh start 8h --display` |
| Check it | `keep-awake.sh status` |
| Stop it | `keep-awake.sh stop` |

For "until 7am", run `date` and convert the gap to minutes.

`start` replaces an earlier session from this script, so the new duration wins.
The script leaves other caffeinate processes alone: agent tools often run their
own short ones, such as `caffeinate -i -t 300`. Do not use `pkill caffeinate`.

Report the end time the script prints. If it warns about battery power, pass
that on. Mention that closing the lid can still put the Mac to sleep.
