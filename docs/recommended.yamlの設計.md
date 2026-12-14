---
tags:
  - github-actions
aliases:
  - recommended.yaml の設計
  - nozo-commitlint
  - secretlint
  - zizmor
  - .github/zizmor.yaml
---

# `recommended.yaml` の設計

全リポジトリ共通のプリセット workflow である `recommended.yaml` は、4 つのチェックを 1 ジョブに束ねて実行します。caller 側の `concurrency` 設定は [PR の push と編集が重なると必須チェックが CANCELLED で止まる](PRのpushと編集が重なると必須チェックがCANCELLEDで止まる.md) を参照してください。

| チェック | 実装 | 主な狙い |
| --- | --- | --- |
| PR タイトル検証 | revert タイトル変換 + `nozo-commitlint`（`@nozomiishii/commitlint-config` 同梱） | caller 側に config や `node_modules` を置かず、ルールを 1 箇所で管理します |
| secretlint | `RUNNER_TEMP` でバイナリを解決し、workspace をスキャン | caller の `devEngines` / `engines` との衝突を避けつつ秘密情報の混入を検出します |
| actionlint | `github:kjanat/actionlint`（mise 経由） | upstream の誤検知回避と attestation 検証を両立します（詳細は [actionlint の構成](actionlintの構成.md)） |
| zizmor | `--persona auditor` 固定（SARIF upload なし） | `informational` を含む全指摘で CI を落とし、警告の放置を防ぎます |

## PR タイトル検証の制約

caller リポジトリの Node 設定や構成ファイルに依存せず、1 箇所のルールで安定して検査できるようにしています。

- 設定の正本は [nozomiishii/configs](https://github.com/nozomiishii/configs/tree/main/packages/commitlint-config) に置き、`--config` や `-g` を渡さず同梱 config で検査します。
- `npx` ではなく mise の npm backend（`npm:@nozomiishii/commitlint-config`）で入れて実行します。
  - caller の `devEngines` / `engines` と runner の Node バージョン差で落ちるのを防ぐためです。
- mise のツール設定に `allow_low_downloads = true` を渡します。
  - ダウンロード数が少ない個人パッケージは確認プロンプトで止まり、`MISE_YES` でも抑止できないためです。
- 検査対象のタイトルは event payload ではなく `gh pr view` で取得します。
  - 直前の step（GitHub の Revert ボタンが作る `Revert "..."` タイトルの自動変換）の結果を反映し、`GITHUB_OUTPUT` や `${{ }}` 経由の改行注入を防ぐためです。
- 既製 action は使いません。
  - [`wagoid/commitlint-github-action`](https://github.com/wagoid/commitlint-github-action) は PR タイトルに非対応で、PR タイトル対応の action（[dreampulse](https://github.com/dreampulse/action-commitlint-pull-request-title) / [lw-ci](https://github.com/lw-ci/action-conventional-pull-request)）は caller 側への config 配置を前提とするためです。

## zizmor の制約

すべての指摘を CI で確実に検知し、抑制する場合は意図が追える形で残します。

- `--persona auditor` 固定で全指摘を CI で落とし、`--min-severity` や `--no-exit-codes` で警告を緩めません。
- Code Scanning の PR コメントは放置されやすいため、SARIF upload は使いません。
- 承認を得て指摘を抑制するときは、継続的な抑制を `.github/zizmor.yaml`、単発の例外だけを該当行の `# zizmor: ignore[<rule>]` に書きます。
- `.github/zizmor.yaml` で ignore・disable・allowlist を足すときは、何を許すかを 1 行のコメントで添えます。
  - 例: `# job の name: は付けても付けなくてもよい`（詳しい経緯は追加した PR に残します）。
