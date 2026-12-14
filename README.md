# Solar Home – battery upsell and referral experiments in Flutter

Homeowners with solar panels but no battery often export power at near-zero or even negative prices without knowing it: on a sunny day the midday surplus floods the grid exactly when it is worth least, and in the evening they buy power back at the full retail price. At the same time, happy customers rarely refer friends, because the app never gives them a moment worth sharing. **Solar Home** uses the household's own data to (1) show what they missed and offer a battery, and (2) turn their best savings day into a shareable referral. Both ideas run as A/B experiments.

## Live demo

**https://assainzh2.github.io/solar-referral-flutter/**

Demo data for one household, June 2026. To see the experiment layer at work, **long-press (press and hold) the "Solar Home" title** to open the debug screen: it shows the user id, assigned variants, a button to switch users, and every logged event live.

<p>
  <img src="docs/screenshots/home.jpg" width="250" alt="Home: today's production, month savings and the personalised battery card">
  <img src="docs/screenshots/report.jpg" width="250" alt="June report: daily savings chart with the best day highlighted and the referral share card">
  <img src="docs/screenshots/debug.jpg" width="250" alt="Debug screen: assigned variants and live list of logged events">
</p>

## Experiment design

Both experiments assign users with a stable hash (see [ADR 2](docs/adr/0002-hash-based-experiment-assignment.md)), log **exposure where the variants start to differ**, and are analysed per user with [`analysis/conversion_by_variant.sql`](analysis/conversion_by_variant.sql). Variants and weights come from remote config ([`assets/config/flags.json`](assets/config/flags.json)), which also has a kill switch per experiment.

### A. `battery_card_copy`: personal numbers vs. generic upsell

| | |
|---|---|
| **Variants** | `control`: "Add a battery and save more". `personal`: "Yesterday you exported 19.0 kWh for almost nothing. A battery would have saved you €3.28." (numbers from the household's own data) |
| **Hypothesis** | Seeing a concrete euro amount they lost yesterday makes the battery relevant, so more users request a quote. |
| **Primary metric** | Quote requests per exposed user, within 7 days of first exposure. |
| **Secondary** | Battery card tap rate. |
| **Guardrails** | 7-day app-open rate (the copy must not feel naggy), support contacts about bills or batteries, notification opt-outs. |
| **When to stop** | Fixed horizon decided up front. Assuming a 2% baseline quote rate and a minimum detectable effect of +0.5 points (α = 0.05, power 80%), that is about 14,000 exposed users per variant, and at least two full weeks so that sunny and cloudy days and weekdays are covered. Stop early only if a guardrail is clearly harmed or the sample ratio is off. |
| **Note** | On dull days the personal copy falls back to the generic text (below €0.50 the number undersells the product). Analysis stays intention-to-treat: those users still count as `personal`. |

### B. `referral_trigger`: share at the savings moment vs. menu only

| | |
|---|---|
| **Variants** | `settings_entry`: referral only in the menu. `savings_moment`: a share card on the monthly report, built around the best savings day ("On 16 June your panels saved you €4.01."). |
| **Hypothesis** | People share when they feel good about a result. Prompting at the best-day moment produces more shares, and therefore more referred households, than a menu entry. |
| **Primary metric** | Share rate: exposed users with at least one share. Exposure is logged on the monthly report in **both** variants, so the denominators are comparable. |
| **North-star (lagging)** | Referred households that sign up, per exposed user. Referrals can convert for 90 days, so this is read later. |
| **Guardrails** | App-open rate, report-screen exits, support contacts about referral rewards. |
| **When to stop** | Assuming a 1% baseline share rate and +1 point minimum detectable effect, about 2,300 exposed users per variant and at least two full weeks. Then decide on share rate, and confirm with referred sign-ups at 90 days. |

## Architecture

```
lib/
  domain/        Pure Dart business rules: savings, missed savings, referrals, rewards
  experiments/   Pure Dart: remote-config flags, hash assignment, event logging
  data/          Fixture-backed HouseholdRepository and demo referrals
  app/           Riverpod providers that wire everything together, theme
  ui/            Screens: home, monthly report, referral, debug
assets/
  fixtures/      30 days of hourly PV, consumption, export and day-ahead prices
  config/        flags.json (stands in for remote config)
analysis/        events table and readout query
docs/adr/        Architecture decision records
```

- **Domain logic is plain Dart** ([ADR 3](docs/adr/0003-domain-logic-free-of-flutter.md)). The rules that cost money when wrong (savings shown to customers, reward payouts, expiry) are unit-tested without Flutter, and a test fails if `lib/domain` imports Flutter.
- **The repository interface** (`HouseholdRepository`) hides where data comes from. The app uses a JSON fixture; a backend-for-frontend client would implement the same method.
- **Riverpod** ([ADR 1](docs/adr/0001-riverpod-for-state-and-dependencies.md)) provides state and dependency injection, so tests override exactly what they need (for example, weights `[0, 100]` to force a variant).
- **Referral rules:** self-referral (same user or same household) is rejected when a referral is created. `RewardLedger` pays at most once per referred household, so replaying a conversion event changes nothing. Referrals expire 90 calendar days after the invite.
- **Savings model:** self-consumed solar is valued at the retail price (spot + €0.16 grid fees). Exported solar earns the spot price, which costs money when it is negative. Missed savings = energy exported at ≤ €0.02/kWh, up to the battery size (default 10 kWh), × the average evening retail price.

## What I would do with real data

- **Size the battery offer from real behaviour:** cap shiftable energy by the household's actual evening consumption, include round-trip losses (~10%), and use the customer's real tariff (dynamic vs. fixed) instead of a flat surcharge.
- **Move conversion events server-side:** quote requests and referred sign-ups come from the CRM, not the app, and the `event_id` key drops duplicate deliveries.
- **Check the experiment's health first:** a sample-ratio check (included in the SQL), pre-experiment app-open rate as a covariate (CUPED) to need fewer users, and segment reads by system size and season, since the personal copy depends on sunshine.
- **Watch novelty:** compare week 1 to week 2 before calling a winner.
- **Close the loop on the referral:** measure how many shared links are opened, how many sign up, and the time to conversion. That is the data to pick the reward amount and the 90-day window.

## How to run

Requires Flutter stable (built with 3.50.1, Dart 3.14).

```bash
flutter pub get
flutter run -d chrome          # or any connected device / simulator
flutter test                   # unit and widget tests
flutter analyze
```

The fixture is generated by a seeded script, so it can be reproduced or changed:

```bash
python3 tool/generate_fixture.py
```

CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) checks formatting, runs `flutter analyze` (zero issues allowed) and the tests, builds the web app and deploys it to GitHub Pages on every push to `main`.

## How this was built

I built this with Claude Code as my AI pair programmer and reviewed every change before it was committed. Working this way also meant checking its output against the data: the fixture numbers were cross-checked with an independent script, and that is how a referral-expiry bug across the daylight-saving change was found (now covered by a test).
