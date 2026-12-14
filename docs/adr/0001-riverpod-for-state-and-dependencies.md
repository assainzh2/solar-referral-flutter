# 1. Riverpod for state and dependency injection

Status: accepted

## Context

The app needs async data (household readings, remote config), values derived
from it (assignments depend on config and user id), and a way to swap
dependencies in tests: fixture vs. backend, a fixed clock, an in-memory event
logger. A growth team runs many small experiments, so a screen's wiring should
be easy to read and to test in isolation.

## Decision

Use `flutter_riverpod` (v3) for both state and dependency injection. Every
dependency is a provider in `lib/app/providers.dart`. Widgets read providers;
domain classes know nothing about Riverpod.

## Consequences

- Tests override exactly what they need, e.g. `featureFlagsProvider` with
  weights `[0, 100]` to force a variant, with no mocking library.
- Derived state updates itself: switching the user id in the debug screen
  re-computes every assignment, and the UI follows.
- One more package to learn compared with `setState` plus `InheritedWidget`.
  For an app this size that cost is small; it is the main reason the tests
  stay short.

## Alternatives considered

- **Provider / InheritedWidget**: works, but async loading and overriding in
  tests take more code.
- **Bloc**: good for event-heavy flows; more boilerplate than this app needs.
