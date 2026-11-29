# Parnas 1972: reference for the information-hiding review

D.L. Parnas, "On the Criteria To Be Used in Decomposing Systems into Modules," *Communications of the ACM* 15(12), Dec 1972, pp. 1053–1058. DOI [10.1145/361598.361623](https://doi.org/10.1145/361598.361623).

## The claim

Any modularization yields small modules with well-defined interfaces. What decides its value is the **criterion** used to cut. Parnas defines a module as "a responsibility assignment rather than a subprogram", and the modularization as the system-level decisions (those affecting more than one module) that must be fixed before independent work can begin.

The three benefits a decomposition should deliver, and that the review grades:
1. **Independent development**: separate teams work with little need for communication.
2. **Changeability**: "drastic changes to one module without a need to change others."
3. **Comprehensibility**: the system can be studied one module at a time.

## The worked example: KWIC index

Input lines → all circular shifts of every line → alphabetized listing.

**Modularization 1 (flowchart).** Input, Circular Shift, Alphabetizing, Output, Master Control. Each module is a processing step. The interfaces between them are in-memory layouts: characters packed four per word, index arrays of (line number, start address).

**Modularization 2 (information hiding).** Line Storage (`CHAR`, `SETCHAR`, `WORDS`, …), Input, Circular Shifter (`CSCHAR`, `CSSETUP`: looks like a line store holding every shift), Alphabetizer (`ALPH`, `ITH(i)`), Output, Master Control. Each module hides one decision; interfaces are function names plus parameter numbers and types.

Both can compile to identical machine code. They differ in the representations used "for changing, documenting, understanding."

## The changeability test

Parnas lists decisions "questionable and likely to change" and counts which modules each one touches:

| Decision | Decomposition 1 | Decomposition 2 |
|---|---|---|
| Input format | 1 module | 1 module |
| All lines held in memory | every module | Line Storage only |
| Four-characters-per-word packing | every module | Line Storage only |
| Index of shifts vs. storing them (or computing on demand) | Shift, Alphabetizer, Output | Circular Shifter only |
| Sort once vs. search on demand vs. partial sort | Alphabetizer and Output (Output expects a finished index) | Alphabetizer only (callers cannot tell when sorting happens) |

This table is the method. Step 1–2 of the skill rebuild it for the system under review.

On independent development: in decomposition 1 the table formats "must be a joint effort among the several development groups"; in decomposition 2 the interfaces are "relatively simple decisions" and work starts earlier. On comprehension: to understand Output in decomposition 1 you must understand the Alphabetizer, the Shifter, and Input; "the system will only be comprehensible as a whole."

## The criterion

> "Every module in the second decomposition is characterized by its knowledge of a design decision which it hides from all others. Its interface or definition was chosen to reveal as little as possible about its inner workings."

Conclusion: "begin with a list of difficult design decisions or design decisions which are likely to change. Each module is then designed to hide such a decision from the others." Because decisions "transcend time of execution, modules will not correspond to steps in the processing." Parnas calls flowchart decomposition "almost always incorrect" as a starting point beyond small systems.

## The over-revealing interface (Parnas's own design error)

The Circular Shifter hid how shifts were stored but **specified their order**. Callers needed only: every shift present, none twice, and a way to map a shift back to its line. Promising the order ruled out a design where shifts are generated already sorted, `ALPH` is empty, and `ITH(i)` returns `i`. Parnas: this "must clearly be classified as a design error." Lesson: every guarantee in an interface is a decision leaked to callers; promise only what callers need.

## Hiding checklist

Parnas's specific rules, with modern equivalents for the review:

1. **A data structure, its internal links, and its access and modify procedures form one module**, not shared by many. *Today:* a struct/table/schema read or written directly from several modules; ORM models passed through every layer; shared mutable dicts.
2. **The calling sequence belongs to the routine it calls.** *Today:* the callee owns its wire protocol, request building, retries, auth, and serialization; callers do not hand-assemble requests.
3. **Control-block formats are hidden in one module**, not used as the interface between modules, because "design evolution forces frequent changes." *Today:* message, event, queue-payload, and file formats used directly by producers and consumers.
4. **Character codes, alphabetic orderings, and similar data are hidden.** *Today:* encodings, collation and sort keys, locale and timezone handling, ID formats, magic constants.
5. **Processing sequence is hidden in one module where practical.** *Today:* ordering assumptions between pipeline stages, init-before-use protocols leaked to callers, eager vs. lazy vs. batched evaluation.

Also from the example: storage medium (memory vs. disk), whether a result is precomputed or computed on demand, and choice of algorithm.

## Hierarchy is a separate property

The "uses" (depends-upon) relation, defined between programs rather than whole modules, should form a partial order. That gives two benefits: upper levels are simpler because they use lower services, and upper levels can be pruned with the lower ones still usable ("start a new tree on the old trunk"). If low-level modules use high-level ones, "level" stops meaning anything. Parnas: a flowchart decomposition can still be hierarchical, so "hierarchical structure and 'clean' decomposition are two desirable but *independent* properties." Grade them separately.

## Efficiency

Fine-grained interfaces mean many cross-module calls, so naive implementation of decomposition 2 is slower than decomposition 1. Parnas's fix is in the implementation, not the design: inline or specially assemble the calls, and "abandon the assumption that a module is one or more subroutines." Modern compilers do much of this. Raise performance only on a hot path, and propose an implementation fix before proposing a merged module.

## Supporting example

Parnas's Markov-algorithm translator, decomposed by hidden decisions (register representation, search algorithm, rule interpretation) instead of compiler phases (syntax recognizer, code generator, runtime), held unchanged for a pure compiler and several interpreters, with much code reusable across them. Processing order in time is not a basis for decomposition.
