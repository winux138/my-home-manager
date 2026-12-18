# Evaluating `write-it-normal`

## The test

The input was `sled-hardware/src/topo_bays.rs` at omicron commit `21226fe4`,
the agent-written version that Eliza then rewrote in omicron#11867. Each run
was a fresh agent told to rewrite the non-test part of the file for
readability, preserve behavior exactly, and leave the tests alone. No run
could see Eliza's rewrite, the network, or the real skill directory. The runs
that had guidance got a held-out copy of the skill with every example from
this module removed, so they couldn't copy the answer.

All three runs built a scratch crate with stub types and checked that the
original's 19 tests passed. The control and v2 also ran large differential
tests against the original.

| Run | Guidance | Wall time | Lines (non-test) | Comment lines |
|---|---|---|---|---|
| Input | (none; agent-written) | | 389 | 58 |
| Eliza's rewrite (#11867) | | | 395 | 77 |
| Control | none | ~26 min | 417 | 115 |
| v1 | first draft of the skill | over an hour | 535 | 178 |
| v2 | this version | ~20 min | 361 | 94 |

## What happened

**v1 was worse than no guidance.** It obeyed the inlining rule literally. It
put the bay classification, the label checks, the property reads, and both
occupant kinds into one 200-line `assemble_bays`, nested four levels deep. It
repeated the same four-line `Err` arm for driver and devfs path four times,
because the rules discouraged a helper. It started seven comment sentences
with "Therefore,", the connective the prose section had recommended. It
wrote multi-paragraph docs for every no-op branch of its private methods. Its
own report said it was unsure about several rules and spent time weighing
them, which likely explains why it took more than twice as long as the
control. Every line was defensible under a rule, and the whole was strange.

**The control was competent but kept the original's structure.** It kept
`bay_kind` and `identify_bay` as free functions, including the
`Result<Option<(DiskVariant, &BayProps)>>` signature Eliza specifically
inlined, and added a `Children` type and a set of `read_*` functions that
return values. It preserved logging exactly.

**v2 was closest to Eliza's rewrite in shape.** It inlined the classification
`match` at the top of the loop, as she did. It returned the first problem with
`?` instead of threading `record_problem` through mutating helpers, replaced
ten copies of an error-mapping arm with one `prop_value` helper, and removed
`props[..4]`, the tuple `let ... else`, and the unreachable `unwrap_or_default`.
Its comments are short and sit where ordering matters. Its approach differs
from Eliza's (she kept `&mut self` `record_*` methods on `ObservedBay`), but
both are reasonable shapes.

**v2 also changed behavior without asking.** Returning at the first problem
means it no longer visits later `nvme` children in a bay that already has a
problem, so some `debug!` and `warn!` lines from `nvme_instance` no longer
appear. It found this with its own differential test and disclosed it, but
the task said to preserve behavior exactly. `SKILL.md` now says a readability
rewrite preserves logging and that a behavior change needs to be asked about
first.

## Changes made because of this test

- Rules became defaults, with the reasons for exceptions stated, and the
  skill now opens by saying the goal is fewer weird patterns, not compliance.
- The inlining rule now describes when to extract as well as when to inline.
- The checklist became a short list of questions.
- The skill warns against repeating one connective or sentence shape.
- Documentation guidance distinguishes public items from private helpers.
- The skill names behavior preservation for rewrites.

## Limits

This is one input file and one run per condition, and the judge (the agent
that wrote the skill) was not blind to which run was which. Timing depends
on how much verification each agent chose to do. A broader evaluation would
use several before-and-after pairs from the review history and have someone
other than the skill's author compare the results against what was merged.
