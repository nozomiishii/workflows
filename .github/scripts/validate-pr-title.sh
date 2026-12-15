#!/usr/bin/env bash
set -euo pipefail

pr_title=$(gh pr view "${PR_NUMBER}" --repo "${REPO}" --json title --jq .title)
printf '%s' "${pr_title}" | nozo-commitlint \
  --help-url https://github.com/nozomiishii/configs/tree/main/packages/commitlint-config \
  --verbose
