#!/usr/bin/env bash
set -euo pipefail

repo="${1:-}"

if [[ -z "${repo}" ]]; then
  repo="$(gh repo view --json nameWithOwner -q .nameWithOwner)"
fi

create_issue() {
  local title="$1"
  local body="$2"
  shift 2

  gh issue create \
    --repo "${repo}" \
    --title "${title}" \
    --body "${body}" \
    "$@" \
    >/dev/null
}

epic_body=$'## Outcome\nA complete 5-8 minute playable loop from boot through calibration, one battle encounter, and a post-battle summary.\n\n## Acceptance criteria\n- Calibration runs before combat\n- One enemy encounter works end-to-end\n- Attack and Guard resolve through graded prompts\n- Event logs support deterministic replay and tuning\n- The public pipeline stays green\n\n## Observable signals\n- Replay-friendly JSONL event stream for the full encounter\n- Manual smoke run succeeds on Linux desktop with Ring-Con integration path available\n'

create_issue \
  'Vertical Slice 01: Calibration to Combat Loop' \
  "${epic_body}" \
  --label type/feature \
  --label slice/v1 \
  --label area/combat \
  --label risk/high \
  --label status/ready

create_issue \
  'LÖVE shell + scene flow' \
  $'## Outcome\nBoot into a clean title flow that can enter calibration, battle, and summary scenes.\n\n## Acceptance criteria\n- Scene transitions are deterministic\n- Resetting the flow returns to a known baseline\n- The shell is stable at native desktop resolutions\n\n## Observable signals\n- Scene transition events are logged\n- The full path can be replayed from a clean start\n' \
  --label type/feature --label slice/v1 --label area/ui --label risk/medium --label status/ready

create_issue \
  'Ring-Con bridge contract' \
  $'## Outcome\nDefine the local protocol and lifecycle for the external hardware bridge.\n\n## Acceptance criteria\n- Connection state messages are defined\n- Sample payload shape is fixed\n- Failure modes surface clearly to the game shell\n\n## Observable signals\n- Bridge status and sample events appear in session logs\n' \
  --label type/feature --label slice/v1 --label area/hardware --label risk/high --label status/ready

create_issue \
  'Calibration flow' \
  $'## Outcome\nCapture neutral, comfortable compress, comfortable expand, and hold tolerance before combat.\n\n## Acceptance criteria\n- Calibration completes in one guided pass\n- Thresholds are stored in a stable profile\n- Invalid calibration states are rejected clearly\n\n## Observable signals\n- Calibration start, step, and completion events are logged\n' \
  --label type/feature --label slice/v1 --label area/hardware --label risk/high --label status/ready

create_issue \
  'Prompt grading core' \
  $'## Outcome\nResolve attack and guard prompts into Fail, Good, or Perfect in deterministic combat state.\n\n## Acceptance criteria\n- Attack and Guard both resolve through the same grading contract\n- Combat outcomes are reproducible from logged events\n- Prompt tuning lives in data, not scattered logic\n\n## Observable signals\n- Prompt inputs, grades, and resulting combat state changes are logged\n' \
  --label type/feature --label slice/v1 --label area/combat --label risk/high --label status/ready

create_issue \
  'Battle UI implementation' \
  $'## Outcome\nShip the anchored battle composition with enemy space, vitals, commands, and central prompt focus.\n\n## Acceptance criteria\n- Native-resolution layout stays readable\n- Prompt focus does not erase battle context\n- Command and vitals regions remain stable during prompt resolution\n\n## Observable signals\n- Manual smoke captures confirm layout behavior across desktop window sizes\n' \
  --label type/feature --label slice/v1 --label area/ui --label risk/medium --label status/ready

create_issue \
  'Event logging + replay' \
  $'## Outcome\nLog the slice as append-only JSONL and support deterministic replay analysis.\n\n## Acceptance criteria\n- Every prompt and combat transition emits structured events\n- Replay input can reconstruct combat outcomes\n- Raw events remain the source of truth for derived metrics\n\n## Observable signals\n- JSONL session logs reconstruct a battle without live hardware input\n' \
  --label type/feature --label slice/v1 --label area/analytics --label risk/high --label status/ready

create_issue \
  'Post-battle summary' \
  $'## Outcome\nPresent the player with a compact result screen after the encounter.\n\n## Acceptance criteria\n- Outcome, grades, and next-step status are visible\n- Summary does not hide whether calibration and prompts succeeded\n- The loop can cleanly return to the title flow or restart\n\n## Observable signals\n- Summary screen emits a final slice result event\n' \
  --label type/feature --label slice/v1 --label area/ui --label risk/low --label status/ready

create_issue \
  'CI + repo automation' \
  $'## Outcome\nKeep formatting, linting, deterministic tests, docs checks, labels, and issue scaffolding aligned.\n\n## Acceptance criteria\n- Required checks match the project contract\n- Label and issue seeding scripts run cleanly against the GitHub repository\n- Public docs remain free of private operational spillover\n\n## Observable signals\n- CI passes on pull requests\n- Repo bootstrap scripts complete without manual fixups\n' \
  --label type/chore --label slice/v1 --label area/repo --label risk/medium --label status/ready
