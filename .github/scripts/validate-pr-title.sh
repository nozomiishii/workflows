#!/usr/bin/env bash
set -euo pipefail

pr_title=$(gh pr view "${PR_NUMBER}" --repo "${REPO}" --json title --jq .title)

# caller の package.json と衝突しないよう RUNNER_TEMP で解決し、npm パッケージから GH_TOKEN と lifecycle script を隔離する
bin=$(
  cd "${RUNNER_TEMP}" && env -u GH_TOKEN NPM_CONFIG_IGNORE_SCRIPTS=true NPM_CONFIG_LEGACY_PEER_DEPS=true npx --yes \
    --package "@commitlint/cli@${COMMITLINT_CLI_VERSION}" \
    --package "@nozomiishii/config@${CONFIG_VERSION}" \
    -c 'command -v commitlint'
)
pkg_node_modules="$(dirname "$(dirname "${bin}")")"

printf '%s' "${pr_title}" | env -u GH_TOKEN "${bin}" \
  --config "${pkg_node_modules}/@nozomiishii/config/dist/commitlint/index.js" \
  --help-url https://github.com/nozomiishii/config \
  --verbose
