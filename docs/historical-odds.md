# Historical championship odds

Team strength is fitted after the last eligible match of each UTC day using the
existing rating computation and its four-year match window. The archive warmup
is unchanged. Current-day ratings can be revised when another result is entered.

The app queues group and day keys after a played fixture changes. Historical
fits share the professional archive. When a result changes the fit, replay
requests from the first affected UTC day wait for matching ratings. Older
requests continue against the published ratings. A changed rating window can
invalidate earlier fits too. Schedule and group configuration edits invalidate
captures only for the groups whose forecast inputs changed.

The daily schedule enqueues missing days for active championships. Compute uses
the scores known through each requested day and the latest eligible rating for
each side. Later matches enter the odds model as unplayed. A missing rating
leaves its request pending while ready requests proceed. The completion hook
rejects stale results before publishing the complete position vectors.

Odds are keyed by UTC kickoff date, or by the fixture's calendar day when
kickoff is unavailable. The chart matches a replay to the last game through its
recorded day even when the calculation runs later. Imported observations and
computed snapshots from before replay are preserved. If a day loses its last
played match, only history published by replay is removed.
Pre-match probability charts use an earlier UTC day so that their rating cannot
include the match being predicted.

## Separate publication boundary check

[`odds-history-capture-boundary.ts`](../tests/odds-history-capture-boundary.ts)
drives the stock bounded runner with two rating days. The second day fails
after the first day has produced rows. The capture supplies neither day for
publication until the retry succeeds. The daily ratings in this app use that
shared capture contract. Championship odds queue each group-day in its own
capture, where one request can complete independently of the next.
