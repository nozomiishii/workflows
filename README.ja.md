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

共通の GitHub Actions ワークフロー。

## ワークフロー

### `recommended`

共通のチェックを 1 つのジョブ（`recommended / required`）でまとめて実行する。使う側のリポジトリに設定ファイルや `package.json`・`node_modules` は不要で、下の YAML を置くだけで動く。

| 対象 | 実行タイミング | 内容 |
| --- | --- | --- |
| PR タイトル | `pull_request` | `Revert "..."` を自動変換し、[`@nozomiishii/commitlint-config`](https://github.com/nozomiishii/configs/tree/main/packages/commitlint-config) で Conventional Commits 形式か検査する |
| 秘密情報 | 常時 | `@secretlint/quick-start` でリポジトリ全体を検査する |
| Markdown | 既定で常時 | [`@nozomiishii/remark-config`](https://github.com/nozomiishii/configs/tree/main/packages/remark-config) で Git 管理下の `.md`（シンボリックリンクを除く）を検査する。`.remarkrc.js` や `.remarkignore` があればそちらに従う |
| ワークフロー | `pull_request`（`.github/**/*.{yaml,yml,sh}` 変更時） | `actionlint`・`shellcheck`・`zizmor` で構文とセキュリティを検査する |

既定では `ubuntu-slim` で動く。private リポジトリで self-hosted runner を使うときは `with: { runs-on: self-hosted }` を指定する。public リポジトリでは [GitHub のセキュリティガイド](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions#hardening-for-self-hosted-runners)に従い、self-hosted runner は使わず既定のままにする。未公開のローカルプリセットを検査する場合など、自前ワークフローで `remark` を実行するリポジトリでは `with: { remark: false }` で無効化できる。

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

### `release-please`

1Password からの GitHub App トークン発行・[Release Please](https://github.com/googleapis/release-please) の実行・生成された `CHANGELOG.md` の `remark` 整形と push を 1 ジョブの `release-please / run` で実行する。使う側のリポジトリは `OP_SERVICE_ACCOUNT_TOKEN` シークレットを渡すだけで動き、`package.json` やフォーマッタの個別導入は不要。

```yaml
name: Release
on:
  workflow_dispatch:
  push:
    branches: [main]
concurrency:
  group: release
  cancel-in-progress: false
permissions: {}
jobs:
  release-please:
    permissions: {}
    uses: nozomiishii/workflows/.github/workflows/release-please.yaml@<sha> # vX.Y.Z
    secrets:
      OP_SERVICE_ACCOUNT_TOKEN: ${{ secrets.OP_SERVICE_ACCOUNT_TOKEN }}
```

モノレポの `tag-component` や `draft: true` 運用での `skip-github-pull-request` / `skip-github-release` などの入力・出力は [docs/release-please.yamlの設計.md](docs/release-please.yamlの設計.md) を参照。

## バージョニング

[Conventional Commits](https://www.conventionalcommits.org/) と [Release Please](https://github.com/googleapis/release-please) でリリースする。使う側はコミット SHA で固定し、同じ行のコメントにタグ名を添えておくと Renovate が更新 PR を作る。

```yaml
uses: nozomiishii/workflows/.github/workflows/recommended.yaml@<sha> # v4.0.0
```

## ドキュメント

設計や各チェックの判断理由は [docs/README.md](docs/README.md) を参照。

## ライセンス

MIT
