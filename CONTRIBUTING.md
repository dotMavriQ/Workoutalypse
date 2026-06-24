# Contributing

## Workflow

- Start from an issue.
- Keep branches short-lived and focused.
- Merge through pull requests.
- Keep each change demonstrable and easy to review.

## Slice-first planning

Use tracer-bullet issues that prove player-facing value early. Infrastructure work should exist to unblock a visible slice, not to drift ahead of it.

## Required checks

Every pull request should satisfy:

1. formatting
2. static linting
3. deterministic simulation tests
4. public docs and metadata sanity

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
