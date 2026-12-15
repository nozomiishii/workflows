#!/usr/bin/env bash
set -euo pipefail

files=()
while IFS= read -r -d '' file; do
  if [[ -f "${file}" && ! -L "${file}" ]]; then
    files+=("${file}")
  fi
done < <(git ls-files -z '*.md' ':(exclude)CHANGELOG.md' ':(exclude)**/CHANGELOG.md')

if (( ${#files[@]} == 0 )); then
  exit 0
fi

# RUNNER_TEMP で解決した node_modules と既定 .remarkrc.mjs を workspace の親に置くことで、
# caller の devEngines / engines との衝突を避けつつ、caller 側に設定や node_modules が無くても動き、
# .remarkrc.js / .remarkrc.mjs による上書きと ESM import 解決も両立させる。
bin=$(
  cd "${RUNNER_TEMP}" && npx --yes \
    --package "remark-cli@${REMARK_CLI_VERSION}" \
    --package "@nozomiishii/remark-config@${REMARK_CONFIG_VERSION}" \
    -c 'command -v remark'
)
pkg_node_modules="$(dirname "$(dirname "${bin}")")"
parent_dir="$(dirname "${PWD}")"
marker="${parent_dir}/.nozo-remark-managed"

cleanup() {
  if [[ -f "${marker}" ]]; then
    rm -f "${parent_dir}/node_modules" "${parent_dir}/.remarkrc.mjs" "${marker}"
  fi
}
trap cleanup EXIT
cleanup

if [[ -e "${parent_dir}/node_modules" || -L "${parent_dir}/node_modules" || -e "${parent_dir}/.remarkrc.mjs" || -L "${parent_dir}/.remarkrc.mjs" ]]; then
  echo "Unexpected pre-existing node_modules or .remarkrc.mjs in ${parent_dir}" >&2
  exit 1
fi

touch "${marker}"
ln -sn "${pkg_node_modules}" "${parent_dir}/node_modules"
printf 'export { default } from "@nozomiishii/remark-config";\n' > "${parent_dir}/.remarkrc.mjs"

"${bin}" --silently-ignore --no-stdout --quiet -- "${files[@]}"
