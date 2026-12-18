# Examples for `write-it-normal`

These are longer illustrations of the defaults in `SKILL.md`. The excerpts
from Eliza's own code show shapes she writes when nobody is reviewing her;
the before-and-after pairs come from her reviews. Excerpts are trimmed, with
`// ...` marking elisions.

## Topology bays: one module, rewritten by Eliza

omicron#11590 split a loop over hardware topology nodes into a dozen small
free functions (`bay_kind`, `identify_bay`, `new_bay`, `add_nvme`, `add_disk`,
`add_ic`, `occupy`, `set_problem`). Eliza rewrote it in omicron#11867 ("attempt
to make the maze of tiny little free functions less confusing"). She did not
inline everything. She inlined the single-use classification step, whose
`Result<Option<(DiskVariant, &BayProps)>>` return type existed only to carry
`continue` back to the loop, and turned the functions that each took
`bay: &mut ObservedBay` into methods with one verb family:

```rust
for node in nodes {
    // First, does this node represent a disk bay at all, and can we read
    // the properties of the node?
    let (kind, props) = match &node.kind {
        // Any "bay" topo node represents a U.2 bay,
        TopoNodeKind::Bay(props) => (DiskVariant::U2, props),
        // A "slot" topo node may represent a number of kinds of slots. It's
        // only a disk if it has the M.2 slot type.
        TopoNodeKind::Slot { slot_type, props } => match slot_type {
            Ok(Some(TOPO_SLOT_TYPE_M2)) => (DiskVariant::M2, props),
            // Not a disk, so skip this node entirely.
            Ok(_) => continue,
            // If we couldn't identify this node at all, return an error, so
            // that we don't incorrectly claim that a previously-identified
            // disk is missing.
            Err(error) => {
                return Err(BayIdentError::SlotType {
                    node: node.key.to_string(),
                    error: error.clone(),
                });
            }
        },
        // Any other topo node kind is not a disk, so skip it.
        _ => continue,
    };

    // Attempt to decode the properties of this bay.
    let mut bay = ObservedBay::try_decode_props(&node.key, kind, props)?;
    // Make sure we have not already visited this bay.
    if bays.iter().any(|other_bay| bay.location == other_bay.location) {
        return Err(BayIdentError::DuplicateLocation { /* ... */ });
    }

    for child in children_of(&node.key) {
        match &child.kind {
            TopoNodeKind::Nvme { instance, driver, devfs_path } => {
                let added = bay.record_nvme_occupant(
                    log, child, instance, driver, devfs_path,
                );
                if added {
                    for disk in children_of(&child.key) {
                        bay.record_namespace(disk);
                    }
                }
            }
            // ...
```

The loop reads as the algorithm. The comments on the arms give the domain
meaning of `continue` and `return`, which the code alone doesn't show. She kept
the `children_of` closure because it has several callers.

In the same review, a property check went from an iterator chain to a loop:

```rust
// Before
// A property that cannot be read makes the bay unreadable before one
// that is missing does.
if let Some(error) = props.iter().find_map(|(prop, _)| prop.as_ref().err()) {
    self.record_problem(topology_problem(&node.key, error));
    return;
}

// After ("yeah, this is way better!")
// If any of these properties could not be read, mark the bay as
// unreadable. This takes priority over the error we will report
// in the next step if a property is readable but unset.
for prop in [manufacturer, model, serial, devfs_path, logical_disk] {
    if let Err(error) = prop {
        self.record_problem(topology_problem(&node.key, error));
        return;
    }
}
```

A closure used as a constructor became a constructor:

```rust
// Before: "another of the weird little closures I find kind of hard to
// understand"
let describe = |occupant| DiskBay {
    location: bay.location.clone(),
    kind: bay.kind,
    occupant,
};
return Ok((describe(device), None));

// After: more like "normal rust code"
return Ok((DiskBay::new(&bay, device), None));
```

Prose from the same PRs:

| Before | After |
|---|---|
| ...the source of truth for which bays exist and what sits behind each one. | ...the source of truth for which bays exist, and for what disks are in each bay. |
| Nothing is behind this bay. | The bay is empty. |
| This bay does not keep the disk. If it read the disk on this poll, report the duplicate; an unreadable bay stays unreadable. | This disk was already reported in another bay. If we read the disk in this bay on this poll, report the duplicate. A previously unreadable bay stays unreadable. |

## Two thin helpers inlined into a closure (omicron#12018)

The original had a free function that mapped over requests, a single-use
method `PowerOffPassRequest::drive_with_timeout`, and a single-use free
function `timed_out_activity` that only its timeout arm called:

```rust
async fn drive_requests_with_timeout<D: PowerOffDriver>(
    log: &Logger,
    requests: Vec<PowerOffPassRequest>,
    driver: &D,
) -> Vec<SledExpungeRequestStatus> {
    stream::iter(requests)
        .map(|request| request.drive_with_timeout(log, driver))
        // ...
}

impl PowerOffPassRequest {
    async fn drive_with_timeout<D: PowerOffDriver>(self, log: &Logger, driver: &D)
        -> SledExpungeRequestStatus
    {
        let Self { listed, current, mut progress } = self;
        let activity = match tokio::time::timeout(
            POWER_OFF_PER_REQUEST_TIMEOUT,
            driver.drive(&current, &mut progress),
        )
        .await
        {
            // ...
        };
        // ...
    }
}

fn timed_out_activity(log: &Logger, progress: &RequestProgress)
    -> SledExpungeRequestActivity
{
    // ... logs, then builds `PowerOffTimedOut` ...
}
```

Eliza suggested putting all of it in the closure, so that "we can just see
basically the whole thing in one place as top-down, straight-line code":

```rust
.map(|PowerOffPassRequest { listed, current, mut progress }| async move {
    let result = tokio::time::timeout(
        POWER_OFF_PER_REQUEST_TIMEOUT,
        driver.drive(&current, &mut progress),
    )
    .await;
    let activity = match result {
        Ok(activity) => activity,
        Err(_) => {
            let operation = progress.operation;
            error!(
                log,
                "driving sled expunge request timed out (it will be \
                 retried on the next activation)";
                "timeout" => ?POWER_OFF_PER_REQUEST_TIMEOUT,
                "operation" => operation.description(),
            );
            SledExpungeRequestActivity::PowerOffTimedOut { operation }
        }
    };
    SledExpungeRequestStatus {
        power_check: progress.power_check,
        ..SledExpungeRequestStatus::new(&listed, activity)
    }
})
```

Three things are worth noticing. The closure destructures its argument in the
parameter position. The multi-line `timeout(...).await` is bound to `result`
before the `match`, rather than being the scrutinee. And `driver.drive` stays
indirect only because tests inject a fake driver; her footnote says
"otherwise, i'd suggest inlining that too!"

## Expressions

```rust
// Before
fn u32_at(b: &[u8], off: usize) -> Option<u32> {
    Some(u32::from_le_bytes(b.get(off..off + 4)?.try_into().ok()?))
}

// After
fn u32_at(b: &[u8], off: usize) -> Option<u32> {
    const LEN: usize = std::mem::size_of::<u32>();
    // Returns `None` if `off` is out of range.
    let bytes = b.get(off..off + LEN)?;
    // This conversion can't fail, because `bytes` is exactly `LEN` bytes
    // long. We use `ok()?` rather than `unwrap()` so that there is no panic
    // site.
    let bytes = <[u8; LEN]>::try_from(bytes).ok()?;
    Some(u32::from_le_bytes(bytes))
}
```

From her own code, a chain she considers fine (maitake, `time/clock.rs`):

```rust
(dur.as_nanos() / tick_duration.as_nanos())
    .try_into()
    .map_err(|_| TimerError::DurationTooLong {
        requested: dur,
        max: max_duration(tick_duration),
    })
```

## Explaining a failed compare-and-swap (omicron#11538)

One query returns both "did we update?" and the row it found. Each early
return rules out one cause, and each comment says what is known at that point.

```rust
// Did we update the problem record?
if updated_id.is_some() {
    return Ok(SetCurrentRevisionOutcome::Updated);
}

// ...I guess not. Okay, let's figure out why by inspecting the current
// state of the problem record we found.
if problem.time_deleted.is_some() {
    return Err(authz_problem.not_found());
}

// The problem record hasn't been deleted, so compare the current
// revision number with the one we're trying to set to determine what's
// going on here.
let current_revision = problem.current_revision();
match current_revision.cmp(&new_revision) {
    Ordering::Equal => Ok(SetCurrentRevisionOutcome::AlreadyCurrent),
    Ordering::Greater => {
        Ok(SetCurrentRevisionOutcome::Superseded { current_revision })
    }
    // The problem exists, is not deleted, and is at an earlier
    // revision, so the only condition that can have failed is the one
    // requiring the revision to exist.
    Ordering::Less => Err(Error::InternalError { /* ... */ }),
}
```

## A loop that breaks with its result (omicron#10936)

```rust
let outcome = loop {
    match self.datastore.fm_sitrep_history_prune(&opctx, params).await {
        // If we have never pruned any sitreps, and the first call
        // indicates that there are no sitreps pruned, then we haven't
        // done anything and can complete immediately.
        Ok(HistoryPruningResult::NotPruned { count })
            if pruned.total == 0 =>
        {
            break status::Outcome::NotPruned { count };
        }
        // Otherwise, if the call indicates nothing was pruned, that
        // means we have completed pruning the table.
        Ok(HistoryPruningResult::NotPruned { count }) => {
            break status::Outcome::Pruned { count };
        }
        Ok(HistoryPruningResult::Pruned { /* ... */ }) => {
            // ... update counters, then go around again ...
        }
        Err(e) => {
            let error = InlineErrorChain::new(&e);
            slog::error!(/* ... */ &error);
            break status::Outcome::Error(error.to_string());
        }
    }
};
```

## A try block without a helper (omicron#11776)

Each `?` exits the `async` block, so every failure reaches one `match` that
cleans up, without a single-use function created only to scope `?`.

```rust
let id = async {
    zone.zones_api.boot(&zone.name).await?;
    // ...
    zone.zones_api
        .id(&zone.name)
        .await?
        .ok_or_else(|| BootError::NoZoneId { zone: zone.name.clone() })
}
.await;
match id {
    // We successfully booted the zone, so return the `RunningZone`.
    Ok(id) => Ok(RunningZone { id: Some(id), inner: zone }),
    // We failed to boot the zone. Halt and remove it now if possible,
    // and then return the error. [...]
    Err(boot_err) => {
        // ...
        Err(boot_err)
    }
}
```

## One guarded match for a policy (omicron#10835)

```rust
match ip {
    // IPv6 addresses that are within the AZ's underlay subnet are not
    // external to the rack.
    IpAddr::V6(v6) if az_subnet.contains(v6) => {
        Err(ExternalIpError::Underlay { ip, subnet: az_subnet })
    }
    // IPv6 addresses that could be on a sled's bootstrap network are
    // always disallowed.
    IpAddr::V6(v6) if BOOTSTRAP_NETWORK_SUBNET.contains(v6) => {
        Err(ExternalIpError::BootstrapNetwork { ip })
    }
    // ...
    // Note that we need not also check if the IP is contained by the
    // rack subnet, because the AZ subnet contains the rack subnet.
    _ => Ok(ip),
}
```

The comment on the wildcard arm explains why a check is absent.

## A decision enum (maitake, `task.rs`)

`StateCell::start_poll` decides what should happen and does nothing else;
`Task::poll` carries it out.

```rust
match test_dbg!(state.start_poll()) {
    // transitioned successfully!
    StartPollAction::Poll => {}
    StartPollAction::Canceled { wake_join_waker } => {
        if wake_join_waker {
            this.as_ref().wake_join_waker();
            return PollResult::ReadyJoined;
        } else {
            return PollResult::Ready;
        }
    }
    // can't poll this task for some reason...
    StartPollAction::CantPoll => return PollResult::Ready,
};

// actually poll the task
let poll = {
    let cx = Context::from_waker(&waker);
    let pin = Pin::new_unchecked(this.as_mut());
    pin.poll_inner(cx)
};
```

## Exhaustive destructuring as a checklist (omicron#11823)

```rust
// IMPORTANT NOTE: this function uses an exhaustive destructuring
// specifically to ensure any newly-added fields are considered. [...] If
// the newly-added field represents data that makes it into the actual
// revision of the problem (which it probably does), you must include it in
// the check for changes here. If it does not, ignore the new field
// explicitly, rather than adding `..`!
let Self {
    // Ignore fields that are not part of the revision being
    // constructed.
    id: _,
    log: _,
    // ...
    // Every other field is part of the new revision being constructed,
    // and we must test whether any of them have changed.
    code,
    summary,
    // ...
} = self;
```

## Two functions instead of a mode parameter (omicron#10533)

`alert_create(..., provenance: AlertProvenance)` branched at runtime on where
the alert came from. Eliza: "this feels like a lot of runtime dynamism just to
be able to share the code [a three-line insert]". It became `alert_create` and
`fm_rendezvous_alert_create`, which share a small private
`alert_create_query`, and the `AlertProvenance` enum went away. Her response:
"i like the current thing better!"

## Prose

| Before | After |
|---|---|
| A failure to read the topology costs only the locations, never the disks. | If the topology cannot be read, the disks are still reported, without locations. |
| failed to discover any MGS; requests see no MGS for their rack | cannot power off any expunged sleds, because MGS clients could not be discovered |
| The driver instance of an `nvme` node, from its `io/instance` property. `None`, with a log line, if the node has no such property or it is not the uint32 topo documents it as. | Returns the driver instance of an `nvme` node, from its `io/instance` property. If the node has no such property, if that property is not a `uint32` (which is the documented type in libtopo), or if the property cannot be read, this function returns `None` and logs a message. |
| An entry with an identifier illumos doesn't define. | An entry with an identifier not defined by illumos. |
| Asks libnvme for what the topology does not record about a controller | Asks libnvme for additional information about a controller not reported by the topology |
| Abandoned: same reconciliation. The payload has no fields that can change, so it only ever drops when the condition clears. | Ensure we have attached "saga has been abandoned" facts to cases which need them. Note that we don't try to replace abandonment facts with newer ones: these facts only include the saga ID, so they can't change for the duration of the case. |
| A write refused | A write was refused |
| The first refusal cancels the stop token. | When a write is refused, the stop token is cancelled. |
