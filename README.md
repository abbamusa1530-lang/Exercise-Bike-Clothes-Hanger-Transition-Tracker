# Exercise-Bike-Clothes-Hanger-Transition-Tracker

This project models the predictable evolution of at-home fitness equipment:

1. **Motivational purchase** – the equipment is bought with peak motivation.
2. **Expensive furniture** – the initial excitement fades and the equipment becomes a static room fixture.
3. **Clothes hanger / obstacle** – the equipment is slowly repurposed to hold clothes or becomes something to walk around.
4. **Garage sale inventory** – eventually it leaves the house entirely.

The system is implemented as a set of Clarity smart contracts using Clarinet.

## Contracts

### `youtube-workout-completion-rate-calculator`

This contract tracks how often users *actually* complete the workout sessions they start, relative to their aspirational behavior (e.g. subscribing to more and more YouTube fitness channels).

Core ideas:
- Each user (principal) can register their workout intentions and completions.
- The contract stores:
  - Total number of video workouts started.
  - Total number of workouts completed.
  - Aggregated statistics across all users.
- It exposes read-only functions that compute completion rates as rational values.

This helps quantify the gap between **intent** (clicking on new workout videos, subscribing to channels) and **execution** (actually finishing the workouts).

### `space-optimization-vs-usage-frequency-paradox`

This contract models how equipment that is supposed to *save time and space* eventually becomes something you have to navigate around.

Core ideas:
- Each user registers a piece of equipment (e.g. exercise bike) and assigns:
  - Intended usage frequency (sessions per week).
  - Actual logged usage.
  - A "space cost" score representing how intrusive the equipment is in the home.
- The contract tracks a simple paradox score per user that grows when:
  - Space cost stays high while usage frequency drops.

This makes it easy to see when an item has effectively transitioned from **fitness tool** to **household obstacle**.

## Development Workflow

This repository is managed with two primary branches:

- `main` – contains the project initialization from `clarinet new` and this `README.md`.
- `development` – contains the smart contract implementations and any additional configuration files.

### Project Setup

The project was initialized with:

```bash
clarinet new Exercise-Bike-Clothes-Hanger-Transition-Tracker
```

This created the Clarinet project structure, including:

- `Clarinet.toml` – Clarinet configuration file.
- `contracts/` – directory where the `.clar` smart contracts live.
- `settings/` – network configuration files.
- `tests/` – test scaffolding for contracts.
- Supporting TypeScript and testing configuration files.

### Contracts on the Development Branch

On the `development` branch, the contracts will be created using:

```bash
clarinet contract new youtube-workout-completion-rate-calculator
clarinet contract new space-optimization-vs-usage-frequency-paradox
```

Each generated contract file in `contracts/` will then be filled with a complete, clean Clarity implementation that:

- Uses proper Clarity data types.
- Avoids cross-contract calls and trait usage (per the requirements).
- Exposes simple public and read-only entry points for recording and querying data.

### Building and Checking Contracts

From the project root:

```bash
clarinet check
```

This command validates that all contracts in `contracts/` are syntactically correct and pass basic static checks.

### Branch and PR Flow

1. Initialize project on `main` (Clarinet scaffolding + README) and push to GitHub.
2. Create `development` branch from `main`.
3. Generate and implement the two contracts.
4. Run `clarinet check` until it passes.
5. Commit changes on `development` with concise, one-line commit messages.
6. Push `development` and open a pull request from `development` into `main`.

A separate `PR-DETAILS.md` file on the `development` branch will contain a clear description of the changes and the rationale behind them.

## Requirements Recap

- Two `.clar` contract files with clean Clarity syntax.
- No cross-contract calls or trait usage.
- Use proper Clarity types and functions.
- Keep implementations simple and focused on the core concepts.
- Maintain `main` for initialization + documentation and `development` for active contract development.
