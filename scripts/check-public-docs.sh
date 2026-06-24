#!/usr/bin/env bash
set -euo pipefail

declare -a files=()

while IFS= read -r file; do
  files+=("${file}")
done < <(
  {
    [[ -f README.md ]] && printf '%s\n' README.md
    [[ -f CONTRIBUTING.md ]] && printf '%s\n' CONTRIBUTING.md
    find docs .github/ISSUE_TEMPLATE -type f \( -name '*.md' -o -name '*.yml' \) 2>/dev/null
  } | sort -u
)

if [[ "${#files[@]}" -eq 0 ]]; then
  exit 0
fi

forbidden_pattern='copilot|gpt|ai-assisted|agents\.md|memory\.md|prompt engineering|llm'

if rg -n -i "${forbidden_pattern}" "${files[@]}" >/tmp/workoutalypse-doc-check.log 2>&1; then
  cat /tmp/workoutalypse-doc-check.log
  rm -f /tmp/workoutalypse-doc-check.log
  echo "Public docs contain forbidden metadata."
  exit 1
fi

rm -f /tmp/workoutalypse-doc-check.log
