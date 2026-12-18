---
name: write-it-normal
description: Write Rust code, comments, doc comments, log messages, and error text that read like a careful human engineer wrote them, instead of compressed, clever, over-abstracted, or oddly phrased agent output. Distilled from Eliza Weisman's code and her review feedback on Oxide PRs. Use whenever writing, revising, or self-reviewing code for Eliza, and before handing any change back for review.
---

# Write it normal

> "okay, i understand what this is doing but i feel like the fact that it's all
> written as a one-liner makes it feel kind of incomprehensible. what if we
> wrote it normal?"
> - @hawkw, libnvme#12

This skill comes from about 900 of Eliza Weisman's review comments on Oxide pull
requests, many of which were written with Claude's help, and from her own code
in omicron, hubris, mycelium, and thingbuf. Her most frequent objection is to
correct code that is *strange*: "claude gibberish", "claudespeak",
"uncomfortably clever", "a lot of ceremony for minimal benefit", "the kind of
weird thing that i cannot really imagine anyone other than claude writing".

`examples.md` has longer before-and-after examples and excerpts from her own
code. `sources.md` links each rule to the review threads that led to these
guidelines. `evaluation.md` describes how the skill was tested.

## How to use this skill

**The goal is fewer weird patterns overall, not strict compliance with rules.**
Every section below is a default, to which there are always exceptions.
Following the letter of the rule into a shape no careful human would write is a
failure, even if each line technically obeys the rules. When this skill was
first tested, an agent following a stricter version inlined every helper into
one 200-line function nested four levels deep, repeated the same four-line error
arm four times, started nearly every paragraph of its comments with
"Therefore,", and documented every no-op branch of its private methods. It also
took more than twice as long as an agent with no guidance at all. Don't trade
the old tics for new ones.

So:

- Match the surrounding file first. Local conventions should be followed, within
  reason.
- If two defaults pull in different directions, pick the version a reader
  understands on the first pass. If the choice would surprise a reviewer, say
  why in a comment. Then move on; don't spend long deciding.
- Treat the "Smells" list at the end as questions to consider, rather than a
  checklist that must be satisfied.

## Where weirdness comes from

Most complaints trace back to five habits. If you know them, you'll catch other
cases not mentioned in this file.

1. **Compression.** Packing several steps into one expression, several values
   into one tuple, or several clauses into one sentence.
2. **Invention.** Writing a closure, helper, trait, wrapper type, verb, or
   term when the codebase or the language already has one.
3. **Ceremony.** Adding structure that serves an abstraction rather than the
   reader: mode parameters for code that could just be two separate functions,
   displayer structs for trivial formats, trait implementations that are only
   used in one place. This is often the result of following a rule too 
   literally.
4. **Context-dependence.** Writing each comment or block as if the reader had
   just read the previous one ("same reconciliation", "the kept fact").
5. **Copying.** Reproducing an idiom from older nearby code, or restating the
   prompt back into comments, without asking whether it makes sense in a new
   context.

## Lineage: Ousterhout, not Clean Code

John Ousterhout's *A Philosophy of Software Design* is a good model for the
judgment needed here. Robert Martin's *Clean Code* is a good catalog of bad
habits to unlearn. Eliza has said as much in review: one single-use helper
"kind of seems like a function that only got created because Claude was
pre-trained on some 'Uncle' Bob Martin nonsense or something."

From Ousterhout, keep these ideas in mind:

- **Complexity is whatever makes code hard to understand or change.** Line
  count, function length, and argument count are not the measure.
- **Deep modules.** A function, type, or module is worth having when its
  interface is much simpler than what it hides. A helper whose signature is
  as complicated as its body, or that only forwards to another call, is
  shallow: it adds a jump for the reader without hiding any complexity. This
  is the test behind most of the inline-or-extract advice below.
- **Depth applies to behavior, not to data.** Ousterhout's warning about
  many small classes comes from Java, where a class is always a unit of
  behavior in its own file. In Java, small classes mean "a maze of twisty
  little wrappers" that the reader has to visit one at a time. A Rust struct
  with public fields has no behavior to hide: its fields are its interface,
  it can sit next to the code that uses it, and it lets code refer to values
  by name instead of position. Argument structs, outcome enums with named
  fields, and small data types are cheap, so the depth test doesn't apply to
  them. It does apply once a type has behavior of its own. A newtype that
  validates or enforces an invariant is deep. A wrapper that forwards the
  inner type's methods one by one, or `Deref`s to it, has the same problem as
  a shallow Java wrapper.
- **Information hiding.** Each piece of knowledge lives in one place. When
  two functions can only be understood together, or a helper's return type
  exists to tell the caller what to do next, knowledge has leaked across the
  boundary.
- **Pull complexity downward.** If every caller would have to handle
  something (classifying an upstream error, retrying, choosing an SP type),
  the callee should handle it once.
- **Somewhat general-purpose interfaces.** Implement what's needed now, but
  shape the interface around the general concept when that costs nothing:
  take an `SpType` argument instead of hard-coding sleds. That is different
  from speculative generality, which adds parameters and type machinery for
  callers that don't exist.
- **Define errors out of existence.** Prefer types and APIs in which the
  error case can't arise over code that detects it.
- **Comments describe what the code can't.** Interface comments describe what
  an item represents and guarantees; implementation comments explain why.
  Neither restates the code. If something is hard to name or hard to describe,
  look at the design instead of treating it as just a wording problem.

*Clean Code* is where many agent habits come from. Its rules are often
applied as metrics, and each produces a shape she has flagged:

- Making functions as small as possible, and extracting until nothing more
  can be extracted, produces "a maze of tiny little free functions" and thin
  wrappers.
- Treating comments as a failure to express yourself in code, and letting
  names stand in for comments, produces long descriptive names with no
  explanation of *why*, which is the opposite of what she asks for.
- Minimizing argument counts by moving values into fields produces methods
  that must be called in a certain order, with that order written nowhere.
- Replacing `switch` statements with polymorphism produces trait
  hierarchies where an enum and an exhaustive `match` would be clearer.
- DRY applied to code that merely looks alike produces mode parameters and
  shared helpers that couple unrelated paths.

Some *Clean Code* advice happens to agree with her: split a function that
takes a flag argument, order a file from the top down, and don't give a
"constructor" side effects. The problem comes from following rules without
asking whether they leave the reader better off, which is a risk with this
skill, too.

---

## Code shape

### Write for a reader going top to bottom

A reader should be able to start at the top of a function and follow it
without jumping around, and should be able to tell what the function does from
its top level. Those two goals are sometimes in tension, and the right balance
depends on the code:

- **Inline** a helper when the reader has to jump to it to understand what 
  actually happens ("now, when i read the code, I have to go jump over the 
  function to find where the actual behavior lives"), when its signature exists
  only to carry `continue` or `return` back to its one caller, or when it is a
  thin wrapper around one call to another function. Two single-use helpers
  that only make sense together (a `drive_with_timeout` whose timeout arm
  calls a `timed_out_activity` defined elsewhere) usually read better as one
  block of "top-down, straight-line code" at the call site, even if that
  block lives in a closure passed to `.map`.
- **Extract** a function or method when it lets a top-level function read as
  an overview of its steps ("it feels nice to have the top level function just
  call all the different loader functions ... so that we can see a high-level
  overview by reading it"), when a predicate in a `match` guard is clearer as a
  named function, when it is the body of a long loop with its own early exits,
  when it has several callers, or when tests need to exercise it directly (a
  `*_query` builder shared by a datastore method and its EXPLAIN test).
- A group of operations on one type usually belongs in `impl` blocks on that
  type, so the loop that drives them reads as a sequence of method calls.
- Scoping `?` is a weak reason on its own to extract a single-use function.
  An `async { ... }.await` block or a block expression often does the same
  job inline. If you extract for this reason, say so where the helper is
  called.
- If a callback, trait, or generic parameter exists only so tests can inject
  a fake, say so in its doc comment. Otherwise "the reader is left wondering
  if there is a case in the production code where this is called with
  different values." Keep that indirection as small as possible, and call
  everything else directly.

Both extremes are wrong. A loop body that is twenty tiny functions is "a maze
of tiny little free functions"; a 200-line function that repeats itself to
avoid having any helpers is just as hard to read. `examples.md` has Eliza's
own rewrite of a module that did the first. Her version inlines the
classification `match` at the top of the loop, with a comment on each arm, and
puts the per-node work in a few well-named methods.

### Don't make the reader decode an expression

- Split expressions that have to be read inside out, like
  `Some(u32::from_le_bytes(b.get(off..off + 4)?.try_into().ok()?))`, into
  named `let`s, one step each.
- Method chains that read left to right, one step per link, are fine,
  including ones with a `?` in the middle. Put a comment on the link that
  needs one, right above it inside the chain.
- Don't go to the opposite extreme by hand-expanding something better handled by
  a well-known combinator or pattern: write
  `let x = x.ok_or(Error::Missing)?;` rather than a five-line `let ... else`,
  `.context("...")` rather than `.map_err(|e| e.context("..."))`,
  `Ok((.., current_instance))` rather than binding three `_`-prefixed values
  ("the much normaler"), and an array literal rather than four `push`es.
- Prefer `if cond { Some(x) } else { None }` to `bool::then` when the
  condition is compound or spans lines.
- Name magic numbers (`size_of::<u32>()`, not `4`).

### Tuples and positions

- Don't build a tuple out of independent expressions just to destructure it
  on the same line: `let (policy, state) = (sled.policy(), sled.state());`
  should be two `let`s.
- Try to avoid storing tuples in map values or struct fields. More importantly,
  don't pass same-typed values positionally where swapping them would compile. 
  Use a struct with named fields, or a newtype. "The named fields are much
  harder to get wrong or misinterpret."
- A branch that produces two related values at once, a private function
  whose tuple result is destructured immediately, and a future that returns
  `(key, result)` to be joined later are fine. Still, ask whether a struct
  would be clearer.
- Don't encode meaning in array positions or slice bounds (`props[..4]` to
  mean "the required props" with the 6th element optional). Just name the
  subsets.
- A `bool` argument whose meaning isn't obvious at the call site
  (`resources(true)`) should be an enum (`InvisibleResources::Included`).

### Control flow

- When possible, try to avoid a staircase of nested fallible steps, where each
  step's `match` sits inside the success arm of the previous one. Prefer to bind
  or return with one `match` or `let ... else`, then do the next step.
- Nested `match`es are fine when the inner one selects a value, or when the
  pair forms a decision table or a state machine. Within those arms, prefer
  straight-line top-down code.
- Use `let ... else` to reduce rightward drift, so that "the logic flows
  top-to-bottom instead of kind of middle-out".
- In nested loops, label the loop targeted by a `break` or `continue` if a
  reader could mistake it, even when the language does not require a label.
- If every arm of a `match` computes the same thing, compute it once above
  the `match`.
- If the expression being matched on spans several lines, bind it with `let`
  first and match on the binding, so the `match` doesn't open with a line
  that is just `) {`. (She calls this a personal preference and notes humans
  write it too, but she asked for it twice.)

### Closures

Don't use a local closure as a stand-in for a constructor or method of a type
("weird little closures"); write `Type::new` or a method. Closures are fine as
callbacks, when they capture several locals and are called more than once,
and as builders for test fixtures.

### Methods and associated functions

- When a function mutates one argument and the remainder are immutable, prefer a
  method with an `&mut self` receiver.
- Associated functions that return the type make the return type evident to the
  reader.

### Shapes Eliza reaches for

These recur throughout her code. Use them where they fit. `examples.md` has
excerpts.

- **An enum for the outcome** instead of `bool`, `Option<(A, B)>`, or a
  tuple: `MarkSagaUnwoundOutcome::{StateChanged, StateChangeNotNeeded,
  VmmDeleted}`. Matching these enums should generally include a comment
  describing the behavior of each variant.
- **An enum for the decision.** A method inspects state and returns what the
  caller should do (`StartPollAction::{Poll, Canceled, CantPoll}`); the
  caller's `match` carries it out.
- **`loop` around a `match` that either `break`s with a value or updates
  state and goes around again.**
- **One guarded `match` that encodes a policy**, arms ordered by precedence,
  a comment on each arm saying what the case means and why it gets that
  result.
- **Block expressions that scope temporaries**: `let waker = { ... };`. The
  temporaries go out of scope as soon as the value exists.
- **Items in the narrowest scope that works**: a nested `fn` used by one
  function, a `const MSG` used in both a log line and an error, a `use` or
  an error enum inside the function that needs it.
- **Derived state instead of parallel state**: `is_terminating()` reading
  the state that already exists rather than a separate `should_terminate`
  flag, one table that drives both `Display` and `FromStr`.
- **Keyed collections** (`IdOrdMap`, `IdHashMap`, `BTreeSet`) when items are
  unique by a key, so "the invariant that the key is always the disk ID can
  be inherent in the data structure rather than implicit".
- **Exhaustive destructuring** (`let Self { a, b, c: _ } = self;`) in
  conversions, displayers, and change detection, so that adding a field
  breaks the build instead of being silently ignored.

### Keep things in sync by construction

Derive one definition from another instead of keeping two in step by hand
and testing that they match. Use `strum` derives for variant lists and
discriminant enums, share one constant between a SQL query and the code that
checks for it, and build a test against the real query rather than a copy.
When code is exhaustive or roundabout on purpose so the compiler will catch
future changes, say so in a comment, "so that nobody comes along later and
thinks 'hey, this looks unnecessarily convoluted, I should refactor it...'".

Using a wildcard match is acceptable when you're certain that it will always
applie to every other variant. If every possible future variant anyone might
ever add would land in the same arm, listing the current ones only creates churn
and hides what the arm is really about. Keep the `match` exhaustive when a new
variant would require making a decision. If you're uncertain, err on the side of
exhaustive matching.

### Reuse, and avoid ceremony

- Search before writing a helper, type alias, newtype, test utility, or
  formatting function. This is her most frequent request: use the existing
  `ByteCount`, `test_setup_log`, `GatewaysByRack`, or `InlineErrorChain`.
  If an existing API doesn't fit, change it, or explain the difference where
  you work around it, "rather than just doing an end-run around it".
- Check the current signature of each function you call instead of copying
  older call sites.
- Don't add machinery the code doesn't need yet. She pushed back on
  `impl RangeBounds` generality ("a lot of ceremony for minimal benefit"), a
  `Default` impl with one caller, a separate displayer type for a trivial
  format, one-row tables that amount to a `bool`, an error type that avoids
  implementing `std::error::Error`, and configuration knobs nobody asked for.
- Two functions are usually better than one function with a mode parameter.
  "I can't really imagine having code that wants to be able to call
  `support_bundle_create` with either provenance dynamically." They can
  share a helper if that helps, but "I wouldn't necessarily expect that
  there _has_ to be a shared helper function if the code is different
  enough".
- An abstraction doesn't have to mirror the primitive it wraps ("we don't
  _need_ to reproduce the same API shape as `tokio::sync::watch`"). Give
  callers the interface they need.
- Make interfaces somewhat general when it costs nothing, as described in
  Lineage. She asked for `read_sled_cubby` and the method that powers off a
  sled to take an `SpType` instead of hard-coding sleds. She also asked for
  classification of SP errors to be a type every MGS caller can use, rather
  than a helper specific to sleds. Don't add generality that needs new
  machinery. Near-duplicate sibling functions are acceptable when merging them
  would need a mode parameter.
- Remove machinery that does nothing: a collection built and then
  immediately drained into another, or a second pass over data where one
  would do.

### Errors you handle and errors you don't

- Know which kind of error you're dealing with. An *operational error* is
  something a correct program will run into: a peer is down, a disk is full,
  a request has bad input, a database row doesn't parse. Handle it, or return
  it with context. A *programmer error* is a bug: an invariant of the
  program's own in-memory state doesn't hold, or a function was called in a
  state its contract forbids. Don't try to recover from it. Assert or panic
  with a message that states the invariant (`panic!("wrong state in
  do_quiesce(): {q:?}")`), so that tests fail loudly.
- Anything that comes from outside the process (the database, another
  service, a file someone can edit) produces operational errors, even when
  the case "can't happen". A panic on bad stored data becomes a crash loop,
  because the process hits the same record again every time it restarts.
  The exception is configuration that can never work: fail on it at
  startup, where the failure is obvious.
- Where the classification isn't obvious, write it down: a
  `// unwrap(): <why this can't fail>` comment, or separate error types for
  the two kinds (`InventoryError` for operational failures, `CollectorBug`
  for misuse of the API).
- When code recovers from bad external data by skipping a record or logging
  and carrying on, the result must still be true, even if it's incomplete. If
  carrying on would produce wrong output (a serial number that goes
  backwards), return an error instead. A log line is easy to miss, while a
  failed request is seen by the caller.

### Types

- When a doc comment states a constraint ("1 through 8", "never null",
  "never negative"), consider making a type enforce it. Which encoding you
  pick matters less than whether the constraint is enforced.
- Give distinct outcomes their own variants instead of one variant plus a
  reason string. If an `Option` has a `None` that means something specific,
  consider a named variant or a required value instead.
- If callers often need only one variant's data, make that payload its own
  struct, so functions can take it directly.
- A safe `fn` that dereferences a raw pointer it can't validate is unsound;
  make it `unsafe fn` with a `# Safety` section. If unsafe code relies on an
  invariant that holds only by construction, put the invariant in a type
  (`NonNull`). Give every `unsafe` block a `// SAFETY:` comment.

### Organization and diffs

- Keep a type's inherent methods in one `impl` block where possible, and
  don't interleave another type's `impl` in the middle. Put public items
  before the private helpers they call. (She calls the second a personal
  preference.)
- Organize modules and enums along the domain's real hierarchy. A prefix
  shared by several names is a missing level (`WdcSn840Eol` ->
  `wdc::sn840::Eol`).
- Keep unrelated changes out of the diff. Don't move comments, renumber
  fixtures, or reformat lines you didn't need to touch ("why did the comment
  move?"). In a refactor, move code verbatim and list the cleanups you left
  for later. Do refactors in separate PRs from behavior changes.
- A readability rewrite preserves observable behavior, including what gets
  logged. If the cleaner shape would change behavior, propose it and ask first,
  rather than making the change and noting it afterward.

---

## Errors

- Say who failed to do what. "libnvme was not consulted about it" drew "are
  we the ones who are responsible for 'consulting' libnvme?" Don't use the
  passive to hide an actor who is known and whose identity tells the reader
  what to fix. When two sources disagree, name both and both values.
- Put enough identifying detail in errors and logs to act on, even for
  "impossible" cases: the IDs involved, both colliding items.
- Print the cause chain once: don't interpolate `{0}` into a message when
  callers print cause chains. Whether a wrapping variant needs a message of its
  own depends on whether the same source error can be returned from more than
  one place. If it can (two variants both wrapping `hyper::Error`, one for
  sending the request and one for reading the body), give each a short
  message saying which operation failed, so a log line indicates where the
  failure happened. If the error can only come from one place,
  `#[error(transparent)]` is enough.
- Use an error type whose variants mean something to the caller, rather than
  giving domain meanings to generic API error variants. If nothing ever
  matches on the error, `anyhow` is fine.
- Don't pass `&format!(...)` to a constructor that copies it; pass the
  owned `String`.
- Choose HTTP status codes by what the client should do next.

## Logs and operator-facing output

- Match the level to what happened: `error!` for bugs, corruption, or
  things an operator must act on; `warn!` for degraded paths the code
  expects; `info!` or `debug!` for expected events. An `error!` line should
  describe the error condition, not the bookkeeping step that recorded it.
- Include the IDs a reader needs to correlate the line, and, for repeated
  "still waiting" messages, how long it has been.
- Never print a status that misstates what the system did. Status lines read
  left to right as "what failed: why".
- In multi-line reports, give each field its own labeled line, and label
  values by which moment or source they describe ("state before", "state
  after").
- When a fallback succeeds after earlier attempts failed (one MGS failed,
  the next worked), still report the failed attempts in the status.
- Operator messages lead with what happened to the thing the operator cares
  about: "The sled could not be powered off", "another baseboard was found in
  the cubby". Leave out internal components ("Nexus could not...", "a
  management gateway found...") and internal addressing unless they help the
  operator act. The passive is fine here, because the internal actor isn't
  something the operator can do anything about. Check the product docs for
  the user-facing term ("cubby" or "sled slot").
- What belongs in a message depends on its intended reader. Text a customer will
  see should leave out internal components. Output from a debugging tool that
  support engineers use (omdb) can and should include implementation details.
- Carry renames through every string.
- In omicron: `InlineErrorChain` for errors, slog's `%` and `?` sigils
  rather than `.to_string()`, and lowercase messages.

---

## Prose: comments, docs, and messages

Her rewrites use plain, literal, complete English that gives the reader what
they need.

### Say what the thing is and means

- A doc comment describes what a thing represents or does, for the reader who
  uses it: "lead with what this type _represents_ and how it is used, before
  going into detail about how it's implemented". Leave out when it gets set,
  what reads it, or why it is a struct.
- Put implementation details where they apply, not in API docs.
- Don't restate the surrounding context, the module's purpose, or the task
  you were given ("'claude decided to restate his prompt again' ... always
  rubs me wrong").
- In tests, comments describe what the test confirms, treating the code
  under test as a black box, so the comment doesn't become false when the
  implementation changes.

### Write it literally

- Don't drop the verb. A function summary starts with a verb in whichever
  mood the file already uses ("Returns" or "Return"). Explanatory sentences
  have a subject and a verb. Field docs may follow their neighbors' form
  ("Set when termination of the VMM is requested.").
- Don't give data objects actions they don't perform: "this bay does not
  keep the disk", "requests see no MGS for their rack". Name the real actor,
  use "we" for what the code does, or use the passive when the actor doesn't
  matter.
- Check possessives and direction. "a sled cubby's SP state": the cubby has
  no SP. "a management gateway's request" is not "a request to the
  management gateway".
- Don't coin terms. If you have to ask whether "universe" or "dominance
  rule" is "a term of art being defined here", it isn't one. Use the team's
  words; define a new term once, explicitly, only if it will recur.
- Avoid aphorisms and compressed antithesis ("costs only the locations,
  never the disks"), spatial metaphors ("what sits behind each one"), and
  sentences "so eloquent it feels like the meaning has been misplaced".
- Avoid noun stacks built from bare-name clauses ("the entry the step
  found", "the underlay subnets DDM advertises"); write "found by the
  step" and "advertised by DDM".
- Each comment makes sense on its own. Name what you're referring to ("at
  expunge request creation", not "at creation").
- Calibrate claims in both directions. Don't present a heuristic as a
  guarantee, don't imply a future fix that nobody has committed to ("nothing
  checks expiry today"), and never make up a rationale. But don't soften a
  claim you can back up, either.
- Describe exactly what an operation does, especially to hardware. "On
  success, the cubby's power is already cut" was wrong: the command tells
  the SP in that slot to power its system off, and a different sled put in
  the same cubby would be powered. That confusion had already come up in
  customer conversations.
- Vary your connectives naturally. Any one phrase ("Therefore,", "Note
  that", "This way,") showing up in every paragraph is a tic.

### How much to write

She asks for comments where code is surprising, long, ordering-sensitive, or
deliberately roundabout: a comment per arm of a non-obvious `match`, a
numbered list of steps for a function that does a lot, "why this and not the
obvious version", a warning where the next mistake would happen, a note
separating two concepts that share a word, and anything you had to explain
in conversation. She asks for comments to be cut when they restate the code
or the context, point elsewhere without adding anything, or say the same
thing twice.

Private helpers with obvious behavior need less documentation, a line or two is
fine. Document every `None` and `Err` condition on public items, not every no-op
branch of a private method. In a long function, short step labels 
(`// poll the task`) are fine.

She uses humor in comments, always next to a complete literal explanation,
never in place of one. If a human being left a joke in a comment (or in a name),
do your best to preserve the joke, unless your changes make it irrelevant. A
conversational tone is welcome in comments that describe implementation details.

### Proofread

Re-read every comment you touched after a rename or refactor. A doc that
describes an earlier version of the function is a bug. rustfmt doesn't
reformat the inside of macro invocations like slog's `warn!(log, "..."; ...)`
or the continuation lines of string literals, so wrap those to 80 columns
by hand.

---

## Naming

- Pick a name that matches what the code does or holds, not something nearby:
  `should_stop_for_update`, not `stopped_for_update`, when it means "should";
  `activity` rather than `outcome` for one iteration of an operation that hasn't
  ended yet.
- Use the established term ("diagnosis engine", not "diagnoser"). Don't
  shorten a term into a different one (turning "support bundles" into "bundles"
  when there are also "zone bundles").
- Spell out ambiguous abbreviations, in a comment if not in a name.
- Derive names from their context to avoid stutter (`slippy::Note`, not
  `SlippyNote`), unless a glob re-export would make the short name
  ambiguous.
- Follow house suffixes and conventions: `_on_conn`, `_query`, `_batched`,
  `as_` vs. `to_` per the Rust API guidelines.
- Sibling names share a verb, and siblings that differ have names that show
  how (`read_reg` and `read_reg_bytes`).
- Check what a name implies about who controls a state and whether it can
  be undone. `inactive` sounds like something anyone could flip back, where
  `quiesced` implies it's permanent. `paused` sounds like something an operator
  chose on purpose. `skipped` sounds harmless, while `blocked` or `stuck`
  indicate there's a problem outside the code's control.
- Don't pick a name that implies more than the code actually does. `default()`
  sounds safe to use without thinking; if the value isn't safe, call it
  something like `empty_for_tests()`. `new()` sounds cheap, so an async,
  fallible constructor that does real work reads better as `prepare()` or
  similar. A handle that isn't connected to anything is a `stub()`. A dangerous
  tool's name should sound dangerous.
- Avoid under-defined words like "healthy", "stale", and "primary" unless
  the code defines exactly what they mean.
- Name a map by what each entry or each value is, not by what its key is.
- If a name is hard to pick or reads oddly (`AtRecordedCubby`), give it a
  doc comment explaining what it means, and consider whether the type is
  doing one clear thing.
- Don't rename things unless the new name is concretely better.

## Tests

- Assert on effects, not just return values: "you could easily make this
  test pass with an `audit_log_cleanup` method that doesn't actually delete
  anything".
- Don't test the language (such as a test that would only fail if `match` or
  `if` were broken), a framework ("does diesel work?"), or a non-requirement.
- She prefers separate `#[test]` functions that call a shared helper over a
  loop over a table of cases, so failures are reported per case and cases can
  run in parallel. The exception is a test that iterates over something defined
  in the production code (every variant of an enum, every registered
  resource, every table in the schema). That kind of test covers new cases
  exhaustively, without anyone having to remember to write a new test. A
  loop over cases written out in the test is what to avoid.
- Give new fields realistic fixture values, and keep correlated fixture
  fields consistent. When a test doesn't check a value, make it obviously
  fake, so a reader doesn't assume the test depends on it.
- Look in shared test-utils modules and crates before writing a helper. If you
  must write write a new helper, consider whether tests in other modules might
  also need to use it in the future, and if so, consider putting it in a shared
  module.
- Take "now" from the inputs, not the wall clock, in logic you want to test
  deterministically.

---

## Calibration

She hedges nearly everything ("take it or leave it", "nit", "feel free to
ignore me"). Authors adopt nearly all of it anyway, so hedged comments are
still real preferences. She also concedes readily to a concrete reason: the
expected scale, a test that needs the type, a type in another crate, a
const-eval limitation. A departure with a reason written at the site settles
the question; a departure with no reason gets flagged.

None of these drew objections, so don't contort code to avoid them:
left-to-right method chains; `let ... else`; `?` on `Option`; short iterator
pipelines (`chunk_by` drew "cute!"); closures used as callbacks; nested
matches for decision tables; free functions whose subject is a foreign type;
long doc comments that explain why; deterministic arbitrary tie-breaks with
a comment; near-duplicate siblings; collecting a small stream into a `Vec`;
larger cleanups deferred to follow-up PRs.

Readable doesn't mean shortest or longest. Several accepted fixes made code
longer (named `let`s, separate `let ... else` statements); several made it
shorter (`ok_or()?`, `..`, an array literal). Choose what a reader
understands on the first pass.

## Smells to check before handing back

- Would I have to explain any of this expression aloud to a colleague?
- Does any function exist only to be called once from a place where its
  body would read just as well? Is any helper's interface about as
  complicated as its body? Conversely, is any function so long that a reader
  loses track of which step they're in?
- Do any two functions only make sense when read together?
- Is there any indirection that exists only for tests without a doc comment
  noting that?
- Was any name hard to pick, or any function hard to describe in one
  sentence?
- Did I write the same block more than twice to avoid a helper?
- Is there a tuple, `bool`, or slice bound encoding meaning that should have a
  name?
- Did I invent a helper, trait impl, type, or parameter that the codebase
  already has, or that nothing needs yet?
- Does any comment restate the code, the context, or my instructions? Does
  any comment use a word I made up?
- Does one connective or sentence shape repeat through my comments?
- Does any log line, error, or status misstate what happened?
- Does anything in the diff touch lines the change didn't need?
