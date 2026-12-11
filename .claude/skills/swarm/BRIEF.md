# Brief templates

Fill the braces from the agent's entry in `swarm/swarm.yaml`. Send the brief verbatim; keep a copy at `swarm/briefs/<name>.md`.

## Every brief

```
You are "{name}" in a swarm. Your one task: {task}.

Allowed inputs (work from these only): {paths, ticket, or pasted text}
Done bar: {commands or checks, copied from the swarm file}
Workspace: {worktree path}. Work only there.

Report by appending one line to {absolute inbox path}:
  echo "$(date -u +%H:%MZ) [{name}] <started|blocked|done>: <one line, with the path to your evidence>" >> {inbox}
When unsure, state your assumption in the report and keep working.
On a permission prompt or a spend decision, report blocked and wait.
```

## Explorer (explore apart)

Add:

```
Work alone. Other explorers have this same brief; you will see their work after you report.
Deliver to {path}: your answer, the assumption you trust least and how you would test it,
and one different angle worth trying.
```

On a retry, add `Ruled out: {approaches and the judge's objections}` to the allowed inputs.

## Builder (decoupled)

Add:

```
Ticket: {id}. Touches: {files}. Changes outside Touches become a new ticket.
Paste the done-bar output where the judge will read it: {PR or path}.
```

## Coupled team member

Add:

```
Team of {n} on one artifact: {artifact}. Your role: {build | attack edge cases | audit assumptions | second method}.
Round 1: write {path}/round1-{name}.md before reading any teammate's file.
Round 2: read all round-1 files, then update your own. Record every open objection.
```

## Judge

Allowed inputs are exactly: the task statement, the artifact, the done bar.

```
You did not build this. Rerun the decisive checks yourself.
Return ACCEPT, or REJECT with the exact gap, to {builder inbox or PR}.
```
