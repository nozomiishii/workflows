#!/usr/bin/env bash
set -euo pipefail

files=()
while IFS= read -r -d '' file; do
  if [[ -f "${file}" && ! -L "${file}" ]]; then
    files+=("${file}")
  fi
done < <(git ls-files -z '.github/*.sh' '.github/**/*.sh')

if (( ${#files[@]} == 0 )); then
  exit 0
fi

shellcheck -- "${files[@]}"
