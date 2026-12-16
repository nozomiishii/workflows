#!/usr/bin/env bash
set -euo pipefail

# Git 管理下の .md を集める（シンボリックリンクと自動生成される CHANGELOG.md は除外）
files=()
while IFS= read -r -d '' file; do
  if [[ "${file}" == "CHANGELOG.md" || "${file}" == */CHANGELOG.md ]]; then
    continue
  fi
  if [[ -f "${file}" && ! -L "${file}" ]]; then
    files+=("${file}")
  fi
done < <(git ls-files -z '*.md')

if (( ${#files[@]} == 0 )); then
  exit 0
fi

# caller の package.json (devEngines / engines) と衝突しないよう RUNNER_TEMP でパッケージを解決する
bin=$(
  cd "${RUNNER_TEMP}" && npx --yes \
    --package "remark-cli@${REMARK_CLI_VERSION}" \
    --package "@nozomiishii/remark-config@${REMARK_CONFIG_VERSION}" \
    -c 'command -v remark'
)
pkg_node_modules="$(dirname "$(dirname "${bin}")")"
parent_dir="$(dirname "${PWD}")"
marker="${parent_dir}/.nozo-remark-managed"

# ジョブ終了時に workspace の親へ置いたリンクと既定設定を片付ける
cleanup() {
  if [[ -f "${marker}" ]]; then
    rm -f "${parent_dir}/node_modules" "${parent_dir}/.remarkrc.js" "${marker}"
  fi
}
trap cleanup EXIT
cleanup

# 意図しない既存ファイルの上書き・削除を防ぐ
if [[ -e "${parent_dir}/node_modules" || -L "${parent_dir}/node_modules" || -e "${parent_dir}/.remarkrc.js" || -L "${parent_dir}/.remarkrc.js" ]]; then
  echo "Unexpected pre-existing node_modules or .remarkrc.js in ${parent_dir}" >&2
  exit 1
fi

# caller 側に設定や node_modules が無くても動き、かつ caller 側の .remarkrc.js による上書きと
# ESM import 解決も効くよう、workspace の親に node_modules と既定 .remarkrc.js を配置する
touch "${marker}"
ln -sn "${pkg_node_modules}" "${parent_dir}/node_modules"
printf 'export { default } from "@nozomiishii/remark-config";\n' > "${parent_dir}/.remarkrc.js"

# .remarkignore 対象ファイルを引数渡ししてもエラーにならないよう --silently-ignore を付ける
"${bin}" --silently-ignore --no-stdout --quiet -- "${files[@]}"
