#!/usr/bin/env bash
set -euo pipefail

# GitHub の Revert ボタンが生成する `Revert "..."` を conventional commits 形式へ変換する。
# GitHub 側にテンプレート変更機能はない: https://github.com/orgs/community/discussions/121757
new_title="revert: ${PR_TITLE#Revert }"
gh pr edit "${PR_NUMBER}" --title "${new_title}" --repo "${REPO}"
