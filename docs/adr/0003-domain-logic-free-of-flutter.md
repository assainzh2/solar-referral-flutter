# 3. Domain logic kept free of Flutter

Status: accepted

## Context

The rules that cost money if they are wrong live in the domain: savings
figures shown to customers, referral rewards, and expiry. They should be easy
to test, easy to review, and possible to move to a backend or a shared
package later.

## Decision

`lib/domain` is plain Dart: no Flutter, no Riverpod, no UI packages. Data
sources sit behind interfaces (`HouseholdRepository`), and the fixture
implementation takes a loader function instead of calling `rootBundle`. The
experiment code in `lib/experiments` follows the same rule.

## Consequences

- Unit tests run as plain Dart tests, with hand-made data and no widget tree.
- A test (`test/domain/domain_purity_test.dart`) fails if anyone imports
  Flutter into `lib/domain`, so the rule doesn't erode over time.
- Swapping the fixture for a backend-for-frontend client means adding one
  class that implements `HouseholdRepository`; screens and rules do not change.
- A little more wiring in `lib/app/providers.dart` to connect plain classes to
  the UI.
