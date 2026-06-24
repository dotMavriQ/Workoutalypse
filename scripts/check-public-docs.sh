#!/usr/bin/env bash
set -euo pipefail

declare -a files=()
log_file="$(mktemp)"
trap 'rm -f "${log_file}"' EXIT

while IFS= read -r file; do
  files+=("${file}")
done < <(
  {
    [[ -f README.md ]] && printf '%s\n' README.md
    [[ -f CONTRIBUTING.md ]] && printf '%s\n' CONTRIBUTING.md
    find docs .github -type f \( -name '*.md' -o -name '*.yml' -o -name '*.yaml' \) 2>/dev/null
  } | sort -u
)

if [[ "${#files[@]}" -eq 0 ]]; then
  exit 0
fi

forbidden_pattern='copilot|gpt|chatgpt|claude|anthropic|openai|ai-assisted|ai generated|agents\.md|memory\.md|prompt engineering|llm|co-authored-by:\s*copilot'

if rg -n -i "${forbidden_pattern}" "${files[@]}" >"${log_file}" 2>&1; then
  cat "${log_file}"
  echo "Public docs contain forbidden metadata."
  exit 1
fi
