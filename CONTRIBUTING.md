# Contributing

## Workflow

- Start from an issue.
- Keep branches short-lived and focused.
- Merge through pull requests.
- Keep each change demonstrable and easy to review.
- Keep `main` green and protected; land work by squash merge.

## Slice-first planning

Use tracer-bullet issues that prove player-facing value early. Infrastructure work should exist to unblock a visible slice, not to drift ahead of it.

## Definition of ready

Before implementation starts, the issue should name:

1. the player or operator outcome
2. the affected systems and contracts
3. the observable proof that the change worked
4. the validation path, including replay or hardware expectations when relevant
5. the rollback boundary or sequencing risk

## Mainline policy

- `main` should require passing checks before merge.
- Prefer squash-only merges for a clean replayable history of slice decisions.
- Protect `main` from force-pushes.
- Reapply policy with `scripts/bootstrap-branch-protection.sh` if repository settings drift.

## Required checks

Every pull request should satisfy:

1. formatting
2. static linting
3. deterministic simulation tests and replay fixtures
4. bridge CLI smoke checks
5. public docs and metadata sanity

## Label taxonomy

- `type/*`
- `area/*`
- `risk/*`
- `slice/*`
- `status/*`

Use `scripts/bootstrap-labels.sh` to seed labels and `scripts/bootstrap-slice-issues.sh` to seed the first epic and child issues once the GitHub repository is connected.

## Definition of done for early slice work

- The change keeps combat state deterministic.
- New content is data-driven where practical.
- Logs remain replay-friendly.
- Public-facing docs stay clean and product-focused.
- Breaking protocol or replay changes update fixtures, docs, and decision records together.

## Stable decisions

- Record durable architecture decisions under `docs/adr/`.
- Update the relevant ADR when a breaking decision changes rather than letting implementation drift silently.

## Hardware certification

Use `docs/hardware-certification.md` when a change touches the Ring-Con bridge, calibration behavior, or live input handling.
