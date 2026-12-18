# Sources for `write-it-normal`

This file records where each rule in `SKILL.md` came from, so that a reader
can check a rule against the original review thread before relying on it. The
rules were extracted in December 2026 from `@hawkw`'s inline review comments,
review summaries, and conversation comments on these pull requests:

| PR | Author | Subject |
|---|---|---|
| [omicron#10592](https://github.com/oxidecomputer/omicron/pull/10592) | smklein | `[fm]` saga diagnosis engine |
| [omicron#11279](https://github.com/oxidecomputer/omicron/pull/11279) | smklein | disk chassis locations in sled inventory |
| [omicron#11590](https://github.com/oxidecomputer/omicron/pull/11590) | smklein | topo instead of devinfo for disks |
| [omicron#11924](https://github.com/oxidecomputer/omicron/pull/11924) | sunshowers | `sled_expunge_request` table, types, and authz |
| [omicron#11941](https://github.com/oxidecomputer/omicron/pull/11941) | sunshowers | sled expunge request creation |
| [omicron#11992](https://github.com/oxidecomputer/omicron/pull/11992) | sunshowers | sled expunge trust quorum step |
| [omicron#12018](https://github.com/oxidecomputer/omicron/pull/12018) | sunshowers | sled expunge power-off step |
| [omicron#12028](https://github.com/oxidecomputer/omicron/pull/12028) | sunshowers | `GatewayClient::read_sled_cubby` |
| [libnvme#12](https://github.com/oxidecomputer/libnvme/pull/12) | JustinAzoff, smklein | health log page support |

There was also [omicron#11867](https://github.com/oxidecomputer/omicron/pull/11867),
which Eliza wrote herself to restructure the code in omicron#11590. It is the
source of the topology-bays example in `examples.md`, and it is the most
direct evidence of the code shape she prefers.

## Second round (December 2026)

The first draft was too strict, and the first test showed it (see
`evaluation.md`). The revision drew on three more sources:

- **Her reviews on 51 more PRs**, mostly omicron, plus propolis#1266,
  libnvme#21, and hubris#2791: about 650 more comments. These added the
  "extract for an overview" side of the helper rule (omicron#10541), the
  explicit rejection of "scopes `?`" as a reason for a helper (omicron#11253),
  the compact-idiom direction ("the much normaler", omicron#11504), the
  ceremony pushback (omicron#10108, #10090, #10200, #10533, #11331, #11487),
  separate functions instead of mode parameters (omicron#10533, #10535),
  keyed collections (omicron#10877, #10460, #10353, #10541), exhaustive
  destructuring (omicron#10200, #10143, #10210), panic policy (omicron#10345,
  #10399, #11380), diff hygiene (omicron#10535, #11504), doc comments that say
  what a thing means (omicron#10533, #11173), the dislike of table-driven
  tests (omicron#11504), and most of the naming section.
- **Her own omicron PRs** (34 of them, in Nexus, FM, sled-agent,
  illumos-utils, sp-sim, and common). The "Shapes Eliza reaches for" section
  and most of `examples.md` come from these, especially omicron#11538,
  #10936, #11696, #11727, #11776, #10835, #11816, #11462, and #11823.
- **Her code outside omicron**: parallel-task-set, hubris, MGS, pmbus, and
  older code in mycelium/maitake and thingbuf, written before AI coding
  assistants. These confirmed that the shapes in her omicron code are her own
  (loop-with-match, decision enums, block expressions, question-form
  comments) and showed which draft rules her own code breaks: nested matches
  in state machines, left-to-right method chains, private tuple returns, and
  short step-label comments.

Rules that her own code or later reviews contradicted were loosened rather
than kept with exceptions bolted on: "one step per statement", "no nested
`match`", "inline single-use helpers", the tuple rules, "every comment is a
complete sentence", the function-summary mood, and "wait for more than two
implementations" (dropped as overfitted).

## Third round (December 5, 2026)

Eliza left more review comments on omicron#11992 and omicron#12018 after the
first extraction. New or strengthened rules from them:

- Bind a multi-line `match` scrutinee with `let` first: the `WriteOutcome`
  thread in 11992 (`sled_expunge.rs`) and the `tokio::time::timeout` thread
  in 12018. In 11992 she added: "not convinced this one is particularly
  exclusive to LLMs, i see it in human-written code a lot too, i just
  personally try to avoid it!"
- Inline thin single-use helpers into one top-down block: the
  `drive_with_timeout` and `timed_out_activity` threads in 12018.
- Say when indirection exists only for test injection: the `discover_mgs`
  callback and `PowerOffDriver` trait threads in 12018.
- Somewhat general-purpose interfaces: the `ignition_power_off` thread in
  12018, building on the `read_sp`/`GatewaySpError` thread in omicron#12028.
- Apply the same error classification to sibling operations: the
  `IgnitionPowerOffFailed` thread in 12018.
- Describe exactly what a hardware operation does: "the cubby's power is
  already cut" in 12018.
- Operator text without internal component names, and reporting failed
  attempts even after a successful fallback: the `messages.rs` and omdb
  threads in 12018.
- An oddly named type needs a doc comment: `AtRecordedCubby` in 12018.
- rustfmt doesn't reformat macro invocations: the 80-column thread in 11992
  (the author's reply supplied the reason).

Two comments from this round were not added as rules, because she conceded
them: returning a stream instead of collecting it ("the `Vec` we allocate
here is going to have like 0-3 elements in it, so who cares"), and logging a
status-serialization failure (the background task framework already logs the
result).

## The Lineage section

The Lineage section in `SKILL.md` maps the guidance to John Ousterhout's *A
Philosophy of Software Design* (deep modules, information hiding, pulling
complexity downward, somewhat general-purpose interfaces, defining errors out
of existence, comments that describe what code can't) and contrasts it with
Robert Martin's *Clean Code*, at Eliza's request. The book descriptions are
paraphrased from memory of the books, not quoted, and are worth checking
against the text if any of them matter for a decision. The "Uncle Bob" quote
is from omicron#11253.

The "Depth applies to behavior, not to data" bullet comes from Eliza's own
explanation in conversation of why her preference for small newtypes and
argument structs doesn't conflict with Ousterhout's warning about many small
classes. In Java a class is always a unit of behavior and usually a file, so
small classes become "a maze of twisty little wrappers". In Rust a struct can
be plain data that names two values in a file that still reads top down.

Across the nine PRs there were about 270 `@hawkw` comments. In nine of them,
she attributed a construction or a comment to Claude:

- [10592 r3606112341](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606112341): "claude gibberish"
- [10592 r3606424789](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606424789): "did claude write it?"
- [10592 r3606341392](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606341392): "Claude _loves_ writing this exact thing"
- [11279 r4030806304](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r4030806304): "claudespeak"
- [11590 r4648628774](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4648628774): "a weird claude-ism"
- [11924 r4760519334](https://github.com/oxidecomputer/omicron/pull/11924#discussion_r4760519334): "(though Claude seems to love it)"
- [11941 r4776924957](https://github.com/oxidecomputer/omicron/pull/11941#discussion_r4776924957): "cannot really imagine anyone other than claude writing"
- [12018 r4805869666](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4805869666) and [r4805893778](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4805893778): "claudeprose", "claudebabble"

Her approving review on omicron#11279 also says: "I took the liberty of
rewriting some bits that felt particularly gallingly Fable 5-y." The doc
comment rewrites she made in that review are the source of several entries in
the prose tables.

## By section of `SKILL.md`

### Code shape

- One step per statement: [libnvme r4807798295](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4807798295) ("what if we wrote it normal") and [libnvme r4807860828](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4807860828) (`cbs`).
- Tuples built only to be destructured: [11941 r4776924957](https://github.com/oxidecomputer/omicron/pull/11941#discussion_r4776924957), [libnvme r4807742924](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4807742924), [libnvme r4807744875](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4807744875), and [11924 r4760519334](https://github.com/oxidecomputer/omicron/pull/11924#discussion_r4760519334). The last one is where the author kept the `(None, None)` form for consistency with the arms that bind `Some`.
- Flat control flow: [11279 r3991866558](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r3991866558) (nested `match`) and [11279 r4030846691](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r4030846691) (an `Option` used to recover which branch ran).
- Plain loops: the `find_map` rewrite in omicron#11590 (the final form is praised in [r4649787471](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4649787471)), and the `ToString -> collect -> join` rewrite in [11992 r4792907302](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4792907302). For the opposite case she didn't care about, see [11279 r4041290877](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r4041290877) (`filter_map`).
- Meaning hidden in positions: [11590 r4648512136](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4648512136) (`props[..4]`), [11590 r4557780243](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4557780243) (`carried_pass`), and [libnvme r4559271194](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4559271194) (`(u16, u16)`).

### Functions, closures, and where code lives

- Tiny single-use functions: [11590 r4636426901](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4636426901), [11590 r4636401558](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4636401558), [11924 r4760651589](https://github.com/oxidecomputer/omicron/pull/11924#discussion_r4760651589) (she conceded because of later callers in the PR stack), and the `internal_step` thread in libnvme#12. Her withdrawn objection about a closure that is "used enough times" is [11590 r4636628496](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4636628496).
- Closures used as constructors: [11590 r4648584839](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4648584839).
- Functions that belong on the type: `TqDecision::for_status` and `SledExpungeRequestStatus::new` in omicron#11992, `BayDescription::from_topology` in omicron#11590, and the methods on `GatewayClient` in omicron#12018 and omicron#12028. The exceptions she named (a type in another crate, a constructor that logs) are in the `stale_activity` thread in omicron#11992.
- Standard traits: [11992 r4803591796](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4803591796) (`Display`), [11924 r4760700157](https://github.com/oxidecomputer/omicron/pull/11924#discussion_r4760700157) (`EnumDiscriminants`), the `strum` "all variants" thread in omicron#10592, and the `from_devinfo`/`from_topo` thread in omicron#11279.
- Reuse, and changes made around an existing API instead of to it: [12018 r4805848766](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4805848766) (`GatewaysByRack`), [12018 r4806748832](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4806748832) (put the helper where other code can use it), [11941 r4762198295](https://github.com/oxidecomputer/omicron/pull/11941#discussion_r4762198295) (the `dropshot::HttpError` workaround), and the `internal_error(&format!(...))` suggestions in omicron#11941.
- Premature abstraction: [10592 r3606363417](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606363417) ("more than 2") and [10592 r3606371284](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606371284) (the convention exception). The counterexamples, where she wanted cheap generalization at the first caller, are in omicron#12028: take `SpType` as a parameter, and make the SP error classification a reusable type.
- Sync by construction: [11924 r4701607899](https://github.com/oxidecomputer/omicron/pull/11924#discussion_r4701607899), plus the `time_completed` thread in omicron#11924.
- Code with no consumer: [11992 r4793724615](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4793724615) (intermediate `IdOrdMap`), [11992 r4793673831](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4793673831) and [r4793734237](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4793734237) (the duplicated CAS check), and the `SledExpungeRefusal` thread in omicron#11941 (where she conceded because tests consume the enum).
- File organization: [11924 r4760539293](https://github.com/oxidecomputer/omicron/pull/11924#discussion_r4760539293) (split `impl` block), the "public functions first" thread in omicron#11924 (declined by the author), and the module layout comment in libnvme#12's conversation.

### Types

- `NonNull` and SAFETY comments: [libnvme r4790440911](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4790440911), resolved in [r4803950906](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4803950906).
- Unsound safe `fn`: [libnvme r4559343246](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4559343246).
- Separate states: [11924 r4701632648](https://github.com/oxidecomputer/omicron/pull/11924#discussion_r4701632648).
- Her `const fn` mistake: [libnvme r4635937104](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4635937104).

### Errors

- Who failed to do what: [11590 r4557754141](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4557754141).
- Building each message once: [10592 r3606238359](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606238359).
- Returning the concrete error type: [11924 r4701702686](https://github.com/oxidecomputer/omicron/pull/11924#discussion_r4701702686).
- Error classification as a reusable type with a `#[source]`, rather than a one-off helper that logs and stringifies: the `GatewaySpError` thread in omicron#12028, and the `CubbyUnidentified` thread in the same PR, where she would have kept the source error if `nexus-types` could depend on the client crate.
- `#[error(transparent)]`: [libnvme r4559296088](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4559296088) and [r4559316723](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4559316723).
- Hex offsets: [libnvme r4559321567](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4559321567).
- HTTP status codes: the 409 threads in omicron#11941 (conceded as non-blocking).

### Logs and operator-facing output

- Level and message: [11992 r4803707749](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4803707749) and [11992 r4793746195](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4793746195) (the `Ok` arm that logs `error!`). For `error!` versus `warn!`, see the duplicate-instance thread in `sled-hardware/src/illumos/topo.rs` in omicron#11279. There she asked "is this an error or a warning? it seems like we just keep chugging along" and gave the counterargument (a corrupt topology tree) herself, so `SKILL.md` states the rule in terms of what the condition means rather than whether execution continues.
- Warning on recovery paths: [10592 r3606375311](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606375311).
- Since-when: [11992 r4803672516](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4803672516).
- Misstated status and the spiral rule: [12018 r4806510522](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4806510522).
- Labels: the `state`/`state after`/`current_state` thread and [11992 r4792833506](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4792833506) ("outcome").
- One field per line: the 80-column thread in omicron#10592. The display redesign is the `location` thread in omicron#11279.
- Internal addressing: [12018 r4806791084](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4806791084).
- slog `.to_string()`: [11992 r4803741024](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4803741024).

### Prose

- Missing verbs: [11279 r4487443383](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r4487443383).
- Aphorisms and metaphors: [11279 r4030806304](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r4030806304) and [11590 r4557290708](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4557290708).
- Invented verbs and actors: [11590 r4648628774](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4648628774), [12018 r4805893778](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4805893778), and the suggestion-only rewrites in omicron#11924, omicron#11279, and omicron#12018.
- A noun followed directly by a subject-and-verb clause: the suggestion-only rewrites in libnvme#12 and omicron#11279. She gave no reason for these, so the rule in `SKILL.md` is inferred from the consistent direction of her edits.
- Possessives: [12018 r4806765754](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4806765754) and [12018 r4806823365](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4806823365).
- Coined terms: [10592 r3606112341](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606112341) ("rotates the fact"), [11924 r4760674225](https://github.com/oxidecomputer/omicron/pull/11924#discussion_r4760674225) ("complete"), and [11590 r4636309633](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4636309633).
- Comments that depend on context: [10592 r3606424789](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606424789) and [11924 r4760719473](https://github.com/oxidecomputer/omicron/pull/11924#discussion_r4760719473).
- Saying things once: [11992 r4793347436](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4793347436), [11279 r4030693886](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r4030693886), [11279 r3991814264](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r3991814264), and [11279 r4030670733](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r4030670733).
- Overclaiming: [11279 r4040970153](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r4040970153).
- Comments she asked for or praised: [11941 r4760832108](https://github.com/oxidecomputer/omicron/pull/11941#discussion_r4760832108) and [r4776873355](https://github.com/oxidecomputer/omicron/pull/11941#discussion_r4776873355) (the numbered summary), [11992 r4795613854](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4795613854) (the passes rationale), [11279 r4487357791](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r4487357791) (slot disambiguation), [10592 r3606468913](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606468913) (the serde warning), [11590 r4636230547](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4636230547) (the module summary), [libnvme r4559280151](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4559280151) (`None` conditions), [11590 r4557742030](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4557742030) (return values), and [11941 r4760850587](https://github.com/oxidecomputer/omicron/pull/11941#discussion_r4760850587) (issue links).
- Proofreading: [11992 r4793358099](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4793358099) and [12018 r4806705022](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4806705022).

### Naming

- [11992 r4792833506](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4792833506) ("outcome"), [11992 r4803622800](https://github.com/oxidecomputer/omicron/pull/11992#discussion_r4803622800) (`NotDrivenYet`), [libnvme r4559302792](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4559302792) (`Disc`), and [11590 r4557657092](https://github.com/oxidecomputer/omicron/pull/11590#discussion_r4557657092) ("PCIe slot").
- She conceded the naming questions about "parsed" (omicron#10592) and `update_mutable_properties` (omicron#11279).

### Tests and fixtures

- [11279 r3991706423](https://github.com/oxidecomputer/omicron/pull/11279#discussion_r3991706423) (realistic fixture values), [libnvme r4790518963](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4790518963) (an unrelated assertion), [12018 r4806066245](https://github.com/oxidecomputer/omicron/pull/12018#discussion_r4806066245) (a test description), and [10592 r3606371284](https://github.com/oxidecomputer/omicron/pull/10592#discussion_r3606371284) (deterministic "now").

## Example text that differs from the merged code

A few examples in `SKILL.md` were edited so that they follow the skill's own
rules and the "who acts" rule in `AGENTS.md`:

- The comments in the `u32_at` example come from Eliza's suggestion in
  [libnvme r4807798295](https://github.com/oxidecomputer/libnvme/pull/12#discussion_r4807798295),
  lightly edited. The merged comments ("`None` if the range is out of
  bounds." and "A slice of `LEN` bytes always converts. `ok()?` avoids a
  panic site.") are terser than the skill allows.
- Her suggestions in omicron#11279 used gerund subjects: "Accepting that name
  too lets us still load those files" and "treating its absence as `None`
  accurately represents that nothing recorded a location". The rules those
  edits support (don't use clipped imperatives as justification; don't grade
  your own code) are hers. The "after" wording in `SKILL.md` is a rewrite.

## Caveats

- Several prose rules come from `suggestion` blocks that had no explanation
  attached. The rules state the direction her edits consistently took. Where
  only one or two edits support a rule, `SKILL.md` says so or hedges it.
- In many of these threads, the "after" text is what the PR author wrote in
  response to her request, not her own wording. The examples in `SKILL.md`
  use the text that was finally merged.
- The calibration list (patterns she saw and didn't flag) is weaker evidence
  than her explicit comments. Absence of an objection is not approval.
