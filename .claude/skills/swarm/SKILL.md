---
name: swarm
description: "Swarm management: swarm file, structure, briefs, judge, budget and close-out for any run where one lead directs several agents (Rex tabs, Workflow scripts, subagent fan-outs). Reach before launching, resizing, restructuring or closing a swarm."
---

# Swarm

A **swarm** is a run where a **lead** directs several agents. This skill is for the lead. It covers management; [`REX.md`](REX.md) holds the launch, wait and close commands, `rex skill show` owns the rest of the CLI, and a repo's own agent guide owns its done bar and hard rules.

## Steps

### 1. Swarm file

Write `swarm/swarm.yaml` from [`SWARM.yaml`](SWARM.yaml) before the first agent starts. The file is the swarm: every phase, agent, cap and gate that will exist is declared in it, and the lead launches exactly what it declares.

- **goal**: one sentence the human would recognise.
- **problems**: a numbered list of the problems this swarm is solving, each in the human's own words, each with the agent that owns it. Every agent traces to one number.
- **done_bar**: commands or checks that someone other than the author can run.
- **baseline**: why several agents beat one agent here. If the task is small or strictly sequential, run one agent and stop reading.
- **caps**: dollars, panes, and an end time. Pane cap = the `panes` number from [`limits.sh`](limits.sh), run on the machine that will host the agents. Pass a higher MB per agent when the work is heavy (large builds, browsers, local models). At 0 or 1, don't swarm there: run one agent, or use another machine. The human may set a lower cap; a higher one needs their approval. The lead directs at most 6 agents itself; past that, each team gets its own sub-lead.
- **gates**: what only the human approves (spend numbers, irreversible actions, anything the repo guide names).
- **lead_may**: the changes the lead makes on its own. Everything else in the file is fixed until a new plan is approved.
- **phases**: in order, each with its structure from step 2, its agents (name, role, model, problem, allowed inputs, workspace), its judge and its exit check.

**Plan, then apply.** Show the human the **plan**: the file on first launch, its diff on every later change, with one line on what will start, what will stop and what it adds to spend. Apply after they approve, and commit the applied version. Adding an agent, swapping a structure and raising a cap are all the same move: edit the file, show the diff, apply. The human steers the same way; when they edit the file, bring the running agents into line with it.

Done when every field holds a number, a command or a name, and the human has approved the plan.

### 2. Structure

Pick by the work in front of you, and pick again at each phase boundary: explore, build and verify want different structures.

| The work is | Structure |
|---|---|
| An open question: which design, which cause, which approach | **Explore apart.** 2–3 explorers get the identical brief and work blind to each other, on different models where available. A judge compares their answers. Run this before any builder starts. |
| Divisible: tickets whose files do not overlap | **Decoupled builders.** One ticket, one worktree, one owner. Builders talk to the board and the judge, and to nobody else. |
| Entangled: one artifact with interacting constraints (an architecture, a hard bug, an evaluation design) | **Coupled team** of at most 4 with distinct roles: build it, attack edge cases, audit assumptions, try a second method. Round 1 runs blind; from round 2 they read each other. |

### 3. Briefs

Each agent gets a brief file built from [`BRIEF.md`](BRIEF.md) and its entry in the swarm file. Every brief lists its **allowed inputs**, copied from that entry: the only material the agent receives. The lead's own hypotheses and preferences stay out of them; explorer and judge briefs carry the task, the inputs and the done bar.

Launch each agent in its own tab of the swarm's Rex session, with the commands in [`REX.md`](REX.md).

Done when each brief names one task, its allowed inputs, its done bar and its report path, and every launched agent's block ID is saved.

### 4. Channels

- Agents report by appending one line to the inbox file named in their brief. The human's input box belongs to the human.
- Status lives on a **board** (a file or a GitHub project) the human can read without asking. Answer "where are we?" with the board.
- A verdict travels from judge to builder directly, on the PR or in the builder's inbox. The lead reads verdicts; it does not carry them.
- The lead waits on events (the inbox file changing, `rex wait` on an agent's block) and sets one long fallback timer.
- An agent on a permission prompt reports `blocked` and the lead surfaces it to the human in that turn.

### 5. Brief the human

The human reads in bursts and was not watching. Each time they return, and at every milestone, lead with a **brief** of at most 5 lines, ordered by the swarm file's problem numbers:

- what changed on each problem since their last message, in outcome words ("#2 sign-in bug: fixed, judge accepted");
- what needs them, stated once;
- spend and pane count against the caps.

Agent names, branch names and process detail stay on the board. A new problem is a change to the swarm file: it arrives as a plan ("New problem #N: <what>, because <why>. Owner: <agent>.") and work on it starts after the human approves.

### 6. Judge

Every "done" passes a **judge** that did not build the work.

- Judge inputs: the task statement, the artifact, the done bar. The judge reruns the decisive check itself and returns `ACCEPT` or `REJECT` with the exact gap.
- When the judge is unavailable, finished work queues for it.
- The lead passes a worker's claim to the human with its evidence path, or labels it `unverified`.
- Two `REJECT`s on the same approach send the work back to **explore apart**, with the ruled-out approaches as an input.

### 7. Budget

Keep `swarm/ledger.md`: one line per spend item against the dollar cap, and the live pane count against the pane cap. Read it at every milestone, and compare the live agents with the swarm file: an agent the file does not declare is declared through a plan or closed. At 80% of any cap, tell the human the number. Stop billed resources (pods, sandboxes) the moment their agent goes idle. Open a pane beyond the cap only after closing one. Rerun `limits.sh` before each phase: it reports how many more agents fit now, on top of those running. If it prints 0, wait for one to finish.

### 8. Close-out

Done when all of these hold:

- The swarm's Rex session is killed, or listed as kept with a reason.
- Every worktree, pod and branch the swarm made is merged, deleted or listed.
- Every output sits in the repo; the scratch directory holds nothing the human needs.
- One row is appended to `~/.claude/swarm-ledger.md`: date, repo, commit of the final swarm file, structure per phase, agent count, wall-clock hours, spend, result against the done bar, number of times the human had to step in, one thing to change.

Then give the human the row and point them to `/retro`.

## Reference

### Lessons and n=1

An incident earns a **guardrail**: a cap, a lock, a check. Add it straight away. A belief that a structure, model mix or prompt *works better* is a claim: record it in the ledger row as `n=1`, and promote it to this skill only after a second run or a held-out check agrees.
