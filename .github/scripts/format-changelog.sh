#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${RELEASE_PRS_JSON:-}" || "${RELEASE_PRS_JSON}" == "[]" ]]; then
  exit 0
fi

branches=()
while IFS= read -r branch; do
  if [[ -n "${branch}" ]]; then
    git check-ref-format --branch "${branch}" >/dev/null
    branches+=("${branch}")
  fi
done < <(
  node -e '
    const prs = JSON.parse(process.env.RELEASE_PRS_JSON || "[]");
    const unique = [...new Set(prs.map((pr) => pr?.headBranchName).filter(Boolean))];
    for (const name of unique) {
      console.log(name);
    }
  '
)

if (( ${#branches[@]} == 0 )); then
  exit 0
fi

# caller の package.json と衝突しないよう RUNNER_TEMP で解決し、npm パッケージから GH_TOKEN と lifecycle script を隔離する
bin=$(
  cd "${RUNNER_TEMP}" && env -u GH_TOKEN NPM_CONFIG_IGNORE_SCRIPTS=true npx --yes \
    --package "remark-cli@${REMARK_CLI_VERSION}" \
    --package "@nozomiishii/remark-config@${REMARK_CONFIG_VERSION}" \
    -c 'command -v remark'
)
pkg_node_modules="$(dirname "$(dirname "${bin}")")"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
gh_bin="$(command -v gh)"

# self-hosted runner の ~/.gitconfig を汚さないようリポジトリローカルに設定する
git config --local user.name "nozomiishii-ci[bot]"
git config --local user.email "nozomiishii-ci[bot]@users.noreply.github.com"
git config --local credential.helper ""
git config --local --add credential.helper "!\"${gh_bin}\" auth git-credential"

for branch in "${branches[@]}"; do
  git fetch --depth=1 origin "${branch}"
  git checkout -B "${branch}" FETCH_HEAD

  files=()
  while IFS= read -r -d '' file; do
    if [[ ( "${file}" == "CHANGELOG.md" || "${file}" == */CHANGELOG.md ) && -f "${file}" && ! -L "${file}" ]]; then
      files+=("${file}")
    fi
  done < <(git ls-files -z '*.md')

  if (( ${#files[@]} == 0 )); then
    continue
  fi

  env -u GH_TOKEN "${bin}" \
    --no-config \
    --use "${pkg_node_modules}/remark-gfm/index.js" \
    --use "${script_dir}/unwrap-strong.mjs" \
    --setting 'bullet:"-"' \
    --setting 'emphasis:"_"' \
    --output \
    --quiet \
    -- "${files[@]}"

  git add -- "${files[@]}"
  if git diff --cached --quiet; then
    echo "No CHANGELOG.md changes on ${branch}"
    continue
  fi

  git commit -m "chore: format CHANGELOG.md" --no-verify
  git push origin "HEAD:${branch}"
done
