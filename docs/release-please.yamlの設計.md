---
tags:
  - github-actions
  - release-please
aliases:
  - release-please.yaml の設計
  - format-changelog
  - CHANGELOG の自動整形
---

# `release-please.yaml` の設計

1Password からの GitHub App トークン発行・`release-please-action` の実行・生成された `CHANGELOG.md` の `remark` 整形と push までを 1 ジョブの `release-please / run` で完結させる reusable workflow。caller リポジトリに `package.json` や `markdownlint-cli2` が無くてもそのまま動く。

```mermaid
flowchart LR
  T["1Password から<br/>GitHub App token 発行"] --> RP["release-please-action 実行"]
  RP -->|"prs 出力が空でないとき"| FMT["Release PR ブランチを取得し<br/>remark で CHANGELOG 整形・push"]
  FMT -->|"App token push で pull_request 発火"| CI["recommended.yaml の<br/>Run remark を通過"]
```

## なぜ `release-please` の後段で AST 整形するのか

`release-please` の生出力には `*` の箇条書き・二重空行・scope やモノレポ同期コミットの太字が含まれ、そのままでは [`@nozomiishii/config/remark`](https://github.com/nozomiishii/config/blob/main/docs/remark-rules.md) の `no-strong` で落ちるため、Release PR が作成・更新された直後に `remark` で AST 整形して同じブランチへコミットする。

| 検討した手段 | 採否 | 理由 |
| --- | --- | --- |
| 同一ジョブ内で `remark` AST 整形して push | 採用 | 発行済みの GitHub App トークンをそのまま再利用でき、caller の `pnpm install` も不要なまま `*` から `-` への統一・空行圧縮・太字の平文展開を 1 パスで行える |
| `release-please` の設定やフックで出力を変える | 見送り | `release-please-action` は GitHub の Git Data API で直接コミットを作るためポストフックが無く、[schemas/config.json](https://github.com/googleapis/release-please/blob/main/schemas/config.json#L101-L105) にも箇条書きや太字のテンプレート設定が公開されていない |
| 別ジョブで `markdownlint-cli2 --fix` を走らせる | 見送り | 1Password の再取得や caller の `pnpm install` が必要なうえ、太字ノードを平文へ戻せず `package.json` のないリポジトリでも動かない |
| `CHANGELOG.md` を `remark` 検査から除外する | 見送り | 自動生成ファイルも含めてリポジトリ内の Markdown 書式を一貫させる方針に合わない |

- `release-please` の [changelog.ts](https://github.com/googleapis/release-please/blob/main/src/updaters/changelog.ts#L22-L39) は `\n###? v?[0-9[]` のバージョン見出し位置だけを探して上に追記する実装のため、既存の箇条書き記号や太字を書き換えても次回のリリース生成に影響しない。
- Release PR が開かれなかった実行では `prs` 出力が空になるため、mise・checkout・整形 step はすべてスキップされる。
- `jdx/mise-action` は `actions/checkout` より前に実行し、一時生成される `mise.toml` が checkout 時のクリーンアップで消えて caller リポジトリの `mise.toml` を上書きしないようにしている。
- `pnpm dlx` によるパッケージ解決と `remark` の実行時は `env -u GH_TOKEN` と `PNPM_CONFIG_IGNORE_SCRIPTS=true` を付け、npm パッケージ側への GitHub App トークン漏洩と lifecycle script 実行を防いでいる。`pnpm` 標準の `strict-peer-dependencies: false` により、Renovate の更新順ズレでもレガシーフラグなしで実行できる。

## 入力

呼び出し側のリポジトリ構成や `draft: true` 運用に合わせて `inputs` で挙動を切り替える。シークレットは `OP_SERVICE_ACCOUNT_TOKEN` を必須で受け取る。

| 入力名 | 既定値 | 用途 |
| --- | --- | --- |
| `runs-on` | `ubuntu-slim` | ジョブを実行するランナーラベル |
| `config-file` | `.github/.release-please-config.json` | `release-please` 設定 JSON のパス |
| `manifest-file` | `.github/.release-please-manifest.json` | `release-please` マニフェスト JSON のパス |
| `skip-github-release` | `false` | `true` にするとリリース作成をスキップし、Release PR の作成・更新と `CHANGELOG.md` 整形だけを行う |
| `skip-github-pull-request` | `false` | `true` にすると Release PR 更新をスキップし、リリース作成だけを行う。`draft: true` でタグも即時作成したい場合は設定 JSON に `"force-tag-creation": true` を併用する |
| `tag-component` | `""` | ルートがリリースを作らないモノレポで `<path>--tag_name` を `outputs.tag_name` に束ねる対象パス |

## 出力

後続のビルド・npm publish ジョブから参照する出力を返す。

| 出力名 | 内容 |
| --- | --- |
| `release_created` | ルートパッケージのリリースが作成されたとき `"true"`、それ以外は `""` |
| `releases_created` | いずれかのパッケージでリリースが作成されたとき `"true"`、作成なしは `"false"`、`skip-github-release: true` のときは `""` |
| `tag_name` | 作成された Git タグ名。`tag-component` 指定時は `<tag-component>--tag_name` の値 |
| `prs` | 作成または更新された Release PR オブジェクト配列の JSON 文字列 |
| `paths_released` | リリースされたパッケージパス配列の JSON 文字列 |

## 注意点

Release PR ブランチへ `chore: format CHANGELOG.md` を追加 push するため、PR 作成時や更新時に `pull_request` イベントが連続して発火する。

- 初回作成時は `release-please` 本体による `opened` と整形コミットによる `synchronize` が別々に走る。caller 側の `concurrency.group` は [PR の push と編集が重なると必須チェックが CANCELLED で止まる](PRのpushと編集が重なると必須チェックがCANCELLEDで止まる.md) に沿って `event.action` で分けているため `opened` 側はキャンセルされないが、ブランチ保護は最新コミットである `synchronize` 側の結果を参照する。
- 既存 Release PR の更新時はどちらも `synchronize` になるため、`cancel-in-progress: true` により整形前の実行が自動でキャンセルされる。

## 見直しのタイミング

`release-please` 側でコミット作成前の公式フォーマット手段が提供されたときに構成を見直す。

- [googleapis/release-please#2042](https://github.com/googleapis/release-please/issues/2042) などでポストプロセッサやテンプレート設定が公式サポートされたら、追加コミット方式からの置き換えを検討する。
