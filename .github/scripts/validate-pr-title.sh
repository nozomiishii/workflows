#!/usr/bin/env bash
set -euo pipefail

pr_title=$(gh pr view "${PR_NUMBER}" --repo "${REPO}" --json title --jq .title)

# caller の package.json と衝突しないよう RUNNER_TEMP で解決し、npm パッケージから GH_TOKEN と lifecycle script を隔離する
bin=$(
  cd "${RUNNER_TEMP}" && env -u GH_TOKEN PNPM_CONFIG_IGNORE_SCRIPTS=true pnpm --silent dlx \
    --package "@commitlint/cli@${COMMITLINT_CLI_VERSION}" \
    --package "@nozomiishii/config@${CONFIG_VERSION}" \
    -c 'command -v commitlint'
)
pkg_node_modules="$(dirname "$(dirname "${bin}")")"
# pnpm は依存をトップレベルへ hoist しないため、実体パスを渡して extends 先を dlx 環境内から解決させる
config_path=$(
  env -u GH_TOKEN node --input-type=module -e '
    import { realpathSync } from "node:fs";
    console.log(realpathSync(process.argv[1]));
  ' "${pkg_node_modules}/@nozomiishii/config/dist/commitlint/index.js"
)

printf '%s' "${pr_title}" | env -u GH_TOKEN "${bin}" \
  --config "${config_path}" \
  --help-url https://github.com/nozomiishii/config \
  --verbose
