---
name: codebase-modules-review
description: 'Review a design, diff, or codebase for information hiding (Parnas 1972): list the design decisions likely to change, then check that each one is a secret owned by exactly one module. Use for modularity or decomposition reviews, when one change ripples across many files, or when deciding where to draw module boundaries.'
allowed-tools: Task, Read, Glob, Grep, Bash, AskUserQuestion
---

# Information-Hiding Review

Review a system the way Parnas compared his two KWIC decompositions: not "does it work?" (both do) but "when a decision changes, how many modules change with it?" Every module should own one **secret**: a design decision it hides from all others behind an interface that reveals as little as possible.

The criteria, the worked example, and the paper's specific hiding rules live in [`PARNAS.md`](PARNAS.md). The reviewer reads it before Step 2.

## Arguments

One of:
- **Design doc path(s)**: a proposed decomposition
- **A fixed point** (commit, branch, merge-base): review the diff
- **Code paths**: review an existing area

If none given, ask. If reviewing a diff, scope the secrets inventory to decisions the diff introduces, moves, or touches.

## Step 1: Gather evidence of change

"Likely to change" is a claim; ground it. Collect:
- `git log --oneline` and `git log --stat` over the area: which files change together (co-change clusters are leaked secrets in plain sight)
- TODOs, FIXMEs, "for now", "temporary", roadmap or design-doc open questions
- External dependencies whose format or contract the code consumes (APIs, file formats, schemas, vendor SDKs)

**Done when** you have a list of candidate decisions, each tagged with its evidence (commit hashes, TODO locations, doc lines) or marked `speculative`.

## Step 2: Launch the reviewer

Launch a Plan subagent (`subagent_type: "Plan"`) with this prompt, filling in the brackets:

```
You are an information-hiding reviewer applying Parnas, "On the Criteria To Be
Used in Decomposing Systems into Modules" (CACM 1972). First read
[path to this skill]/PARNAS.md in full.

Target: [design doc / diff range / code paths]
Change evidence from Step 1: [candidate decisions with evidence]

Work through every pass. Cite file:line for every claim.

### Pass 1: Secrets inventory
Extend the candidate list with any decision in the PARNAS.md hiding checklist
that the target makes. For each decision, record:
  decision | evidence of change (or "speculative") | modules that KNOW it
A module "knows" a decision if changing the decision forces an edit there.
Done when every row has an owner list derived from reading code, not names.

### Pass 2: Change propagation
For each decision with more than one knower, walk the change: "if this
changed tomorrow, edit these N modules." That ripple is the finding.
Rank by (evidence of change) x (number of knowers).

### Pass 3: Flowchart decomposition
Are modules named for and cut along processing steps (load, parse,
transform, render, save) that hand each other shared data layouts? If the
interfaces between modules are data formats rather than operations, say so,
and name the module that should own each format.

### Pass 4: Over-revealing interfaces
For each module interface, list what it promises (ordering, eagerness,
mutability, exposed fields, concrete types, error shapes). For each promise:
does any caller rely on it? A promise no caller needs is the circular-shift
design error from PARNAS.md: it narrows the implementations you can swap in
without changing the interface.

### Pass 5: Uses hierarchy
Map the "uses" relation between modules (program-level where possible). Is it
a partial order: no cycles, no lower layer calling up? Can the top layers be
pruned off and the lower ones reused? Judge this separately from Passes 1-4:
a system can have a clean hierarchy and still leak every secret.

### Pass 6: Independent work and comprehension
Pick the two most central modules. Could someone change or understand each
one by reading only it plus the interfaces it uses? List what else they would
have to read, and why.

### Calibration
- A speculative decision with one knower is fine; note it at most.
- Propose hiding only where evidence of change exists or the leak already
  spans 3+ modules. Every proposed new interface must name the secret it hides.
- Fine-grained interfaces cost calls. Flag performance only on a measured or
  obvious hot path; Parnas's answer is implementation technique (inlining,
  codegen), not merging the modules back together.

### Output
1. Secrets table (Pass 1), sorted by severity
2. Findings by severity: BLOCKER > HIGH > MEDIUM > LOW. Each finding names
   the decision, the knowers (file:line), the evidence, the ripple, and the fix:
   which module should own the secret and what its interface exposes instead.
3. Well-hidden secrets: decisions already owned by one module (confidence
   boosters).
```

**Done when** the subagent returns a secrets table where every row has an owner list, and findings for all six passes (a pass with no findings says so explicitly).

## Step 3: Present

Lead with the secrets table, then findings by severity, then well-hidden secrets. Keep each finding's file:line evidence. Close with the one or two decisions whose hiding would remove the most ripple.

Ask which findings to act on. When the user picks one, sketch the new module boundary: the secret, the owning module, its interface, and the call sites that change.
