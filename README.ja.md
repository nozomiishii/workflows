# workflows

[English](README.md) | 日本語

<!-- Main Image -->
<br>
<div align="center">
  <img src="https://media.giphy.com/media/mvWl6BhmEOt8v4qpMH/giphy.gif" alt="flow" width="480" />
</div>
<div align="right">
  <small>via GIPHY</small>
</div>
<br>

nozomiishii の各リポジトリで共有する GitHub Actions の reusable workflow 集。

## 利用可能な workflow

### `recommended`

共通チェックを 1 ジョブの `recommended / required` にまとめて実行するプリセット。呼び出し側のリポジトリに設定ファイルや `package.json`・`node_modules` を置く必要はなく、workflow ファイルだけで動く。

| チェック | 実行タイミング | 内容 |
| --- | --- | --- |
| PR タイトル検証 | `pull_request` | `Revert "..."` の自動変換と [`@nozomiishii/commitlint-config`](https://github.com/nozomiishii/configs/tree/main/packages/commitlint-config) による Conventional Commits 検査 |
| 秘密情報スキャン | 常時 | `@secretlint/quick-start` によるリポジトリ全体の検査 |
| Markdown 検証 | 常時 | [`@nozomiishii/remark-config`](https://github.com/nozomiishii/configs/tree/main/packages/remark-config) による Git 管理下の `.md` 検査。`**/CHANGELOG.md` とシンボリックリンクは除外し、`.remarkrc.js`・`.remarkrc.mjs`・`.remarkignore` があれば反映される |
| workflow 検証 | `pull_request` で `.github/**/*.{yaml,yml,sh}` 変更時 | `actionlint`・`shellcheck`・`zizmor` による構文検査とセキュリティ監査 |

既定の実行環境は `ubuntu-slim`。private リポジトリで self-hosted runner を使う場合は `with: { runs-on: self-hosted }` を渡す。public リポジトリでは [GitHub のセキュリティガイド](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions#hardening-for-self-hosted-runners)に従い、既定の GitHub-hosted runner を使う。

```yaml
name: recommended
on:
  workflow_dispatch:
  push:
    branches: [main]
  pull_request:
    types: [opened, edited, reopened, synchronize]
concurrency:
  # action ごとに分け、同じ commit の edited と synchronize が互いをキャンセルしないようにする
  group: ${{ github.workflow }}-${{ github.ref }}-${{ github.event.action }}
  cancel-in-progress: true
permissions: {}
jobs:
  recommended:
    permissions:
      contents: read # actions/checkout
      pull-requests: write # write: Revert PR タイトルの変換, read: PR タイトルと変更ファイルの取得
      actions: read # zizmor 監査に必要
    uses: nozomiishii/workflows/.github/workflows/recommended.yaml@<sha> # vX.Y.Z
```

## バージョニング

[Conventional Commits](https://www.conventionalcommits.org/) と [Release Please](https://github.com/googleapis/release-please) でリリースする。呼び出し側はコミット SHA で固定し、末尾コメントにタグ名を添えると Renovate が更新 PR を作成する。

```yaml
uses: nozomiishii/workflows/.github/workflows/recommended.yaml@<sha> # v4.0.0
```

## ドキュメント

設計方針や各ツールの制約は [docs/README.md](docs/README.md) を参照。

## ライセンス

MIT
