# Transitioning the Exercise Bike into On-chain Data

## Overview

This pull request introduces two Clarity smart contracts that capture the lifecycle of at-home fitness equipment and the behavioral patterns around it.

- `youtube-workout-completion-rate-calculator` tracks how many workout videos users start versus how many they actually complete.
- `space-optimization-vs-usage-frequency-paradox` models how bulky fitness equipment occupies space while its real usage declines.

## What Changed

- Added `contracts/youtube-workout-completion-rate-calculator.clar` implementing per-user and aggregate workout statistics.
- Added `contracts/space-optimization-vs-usage-frequency-paradox.clar` implementing equipment registration and paradox scoring.
- Updated `Clarinet.toml` via `clarinet contract new` to register both contracts.
- Ensured `clarinet check` passes for all contracts.

## Design Notes

### youtube-workout-completion-rate-calculator

- Stores a per-user record with total started sessions, total completed sessions, and the last update height.
- Maintains aggregate totals across all users to make global statistics cheap to query.
- Exposes public functions to:
  - Declare started workouts.
  - Declare completed workouts.
  - Record a combined session in a single transaction.
- Read-only helpers expose:
  - Raw user stats.
  - Raw aggregate stats.
  - Per-user completion rate as a rational pair `(numerator, denominator)`.
  - Global completion rate across all users.

### space-optimization-vs-usage-frequency-paradox

- Allows each principal to register a single piece of equipment with:
  - A human-readable label.
  - Intended weekly usage (target sessions per week).
  - A space cost metric that reflects how intrusive the item is.
- Tracks actual weekly usage and a cumulative paradox score that increases when:
  - Actual usage falls below the intended usage, and
  - The space cost remains non-trivial.
- Read-only views expose the stored equipment data and the current paradox score per user, plus aggregate paradox statistics.

## How to Use

1. Deploy the contracts to the desired network using Clarinet or the appropriate deployment tooling.
2. For the workout contract:
   - Call `start-workouts` or `record-session` when beginning workout sessions.
   - Call `complete-workouts` or `record-session` when sessions are actually completed.
   - Use `get-user-completion-rate` and `get-global-completion-rate` to derive high-level behavioral metrics.
3. For the space paradox contract:
   - Call `register-equipment` once to register the primary bulky fitness item.
   - Periodically call `update-usage` to log the real number of weekly uses.
   - Adjust `update-space-cost` if the item is moved, folded, or stored differently.
   - Use `get-paradox-score` and `get-aggregate-paradox` to see how "clothes-hanger-like" the ecosystem has become.

## Constraints and Assumptions

- No cross-contract calls or trait implementations are used.
- Each principal manages its own equipment and workout statistics; there is no shared global registry of identities beyond on-chain principals.
- Completion and paradox scores are expressed using simple integer math so they remain cheap to compute and easy to interpret.

## Testing and Validation

- `clarinet check` is used to validate the contracts' syntax and basic semantics.
- The generated TypeScript test scaffolding can be extended with scenario-based tests (e.g. increasing paradox scores as usage drops) as a follow-up step.
