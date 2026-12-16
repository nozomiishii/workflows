#!/usr/bin/env bash
set -euo pipefail

# npx は cwd の package.json を読むため、caller の devEngines / engines と衝突しないよう
# RUNNER_TEMP でバイナリを解決し、スキャンだけ workspace で実行する。
bin=$(
  cd "${RUNNER_TEMP}" && npx --yes \
    --package "@secretlint/quick-start@${SECRETLINT_VERSION}" \
    -c 'command -v quick-start'
)
"${bin}" "**/*"
