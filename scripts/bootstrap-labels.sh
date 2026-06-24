#!/usr/bin/env bash
set -euo pipefail

repo="${1:-}"

if [[ -z "${repo}" ]]; then
  repo="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
fi

create_label() {
  local name="$1"
  local color="$2"
  local description="$3"

  gh label create "${name}" \
    --repo "${repo}" \
    --color "${color}" \
    --description "${description}" \
    --force \
    >/dev/null
}

create_label "type/feature" "1f6feb" "Player-facing feature work"
create_label "type/bug" "d73a4a" "Incorrect behavior"
create_label "type/chore" "6e7781" "Maintenance or setup work"

create_label "area/combat" "fbca04" "Combat systems and battle flow"
create_label "area/ui" "a371f7" "User interface and presentation"
create_label "area/hardware" "0e8a16" "Device bridge and motion input"
create_label "area/analytics" "5319e7" "Logging, replay, and metrics"
create_label "area/repo" "6f42c1" "Repository workflow and automation"

create_label "risk/low" "bfdadc" "Low rollback risk"
create_label "risk/medium" "f9d0c4" "Moderate rollback risk"
create_label "risk/high" "b60205" "High rollback risk"

create_label "slice/v1" "0052cc" "First public vertical slice"

create_label "status/ready" "0e8a16" "Ready for implementation"
create_label "status/blocked" "d93f0b" "Blocked by another decision or dependency"
create_label "status/in-review" "5319e7" "Currently under review"
