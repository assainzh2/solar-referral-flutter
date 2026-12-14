# 2. Hash-based experiment assignment

Status: accepted

## Context

Each user must see the same variant every time, on every device, including
offline and before any network call returns. Assignment should be
reproducible by analysts and by a backend, and different experiments must not
split users the same way.

## Decision

Assign on the client with a pure function: take SHA-256 of
`"experimentKey:userId"`, read the first 4 bytes as an unsigned integer, take
it modulo the sum of the weights, and walk the cumulative weights to pick the
variant. Variants and weights come from remote config (`flags.json`), which
also has a kill switch per experiment.

## Consequences

- No assignment table and no network round-trip; the same inputs always give
  the same variant. Tests check this, plus a 50/50 split within 48–52% and a
  90/10 split within 1.5 points over 10,000 ids.
- Including the experiment key makes experiments independent of each other.
- Changing weights during a running test moves some users between variants.
  To ramp up, start a new experiment key or use a holdout instead of editing
  weights.
- Exposure is logged separately from assignment, at the point where variants
  differ, so analysis only counts users who could see the change.
- The 32-bit number is built with multiplication, because bit shifts give
  negative numbers when compiled to JavaScript for the web build.

## Alternatives considered

- **Random assignment stored per user**: needs storage and sync, and breaks
  across devices.
- **A third-party experimentation SDK**: the right choice at scale. Here the
  point is to show the mechanism, and the interface would stay the same.
