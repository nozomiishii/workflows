#!/usr/bin/env bash
set -euo pipefail

# pnpm dlx は cwd の package.json を読むため、caller の devEngines / packageManager と衝突しないよう
# RUNNER_TEMP でバイナリを解決し、スキャンだけ workspace で実行する。
bin=$(
  cd "${RUNNER_TEMP}" && PNPM_CONFIG_IGNORE_SCRIPTS=true pnpm --silent dlx \
    --package "@secretlint/quick-start@${SECRETLINT_VERSION}" \
    -c 'command -v quick-start'
)
"${bin}" "**/*"
