---
tags:
  - github-actions
  - design
aliases:
  - recommended.yaml の設計
---

# `recommended.yaml` の設計

全リポジトリ共通のプリセット workflow である `recommended.yaml` について、各チェックの構成と変えてはいけない前提をまとめています。caller 側の `concurrency` 設計は [caller の concurrency group を event.action で分ける](callerのconcurrency-groupをevent-actionで分ける.md) を参照してください。

## 構成の全体像

| チェック | 実装 | 主な狙い |
| --- | --- | --- |
| PR タイトル検証 | `nozo-commitlint`（`@nozomiishii/commitlint-config` 同梱） | caller 側に config や `node_modules` を置かず、ルールを 1 箇所で管理します |
| secretlint | `RUNNER_TEMP` でバイナリを解決し、workspace をスキャン | caller の `devEngines` / `engines` との衝突を避けつつ秘密情報の混入を検出します |
| actionlint | `github:kjanat/actionlint`（mise 経由） | upstream の誤検知回避と attestation 検証を両立します（詳細は [actionlint に kjanat fork を使う](actionlintにkjanat-forkを使う.md)） |
| zizmor | `--persona auditor` 固定（SARIF upload なし） | `informational` を含む全 finding で CI を落とし、警告の放置を防ぎます |

## PR タイトル検証の制約

- 設定の正本は [nozomiishii/configs](https://github.com/nozomiishii/configs/tree/main/packages/commitlint-config) に置き、workflow 側へルールを持ちません。`--config` や `-g` を渡さず同梱 config で検査します。
- `npx` ではなく mise の npm backend（`npm:@nozomiishii/commitlint-config`）で入れて実行します。caller の `devEngines` / `engines` と runner の Node バージョン差で落ちるのを防ぐためです。
- mise のツール設定に `allow_low_downloads = true` を渡します。ダウンロード数が少ない個人パッケージは確認プロンプトで止まり、`MISE_YES` でも抑止できないためです。
- 検査対象のタイトルは event payload ではなく `gh pr view` で取得します。直前の revert タイトル変換の結果を反映し、`GITHUB_OUTPUT` や `${{ }}` 経由の改行注入を防ぐためです。
- 既製 action は使いません。[`wagoid/commitlint-github-action`](https://github.com/wagoid/commitlint-github-action) は PR タイトルに非対応で、PR タイトル対応の action（[dreampulse](https://github.com/dreampulse/action-commitlint-pull-request-title) / [lw-ci](https://github.com/lw-ci/action-conventional-pull-request)）は caller 側への config インストールを前提とするためです。

## zizmor の制約

- `--persona auditor` 固定で全 finding を CI で落とし、`--min-severity` や `--no-exit-codes` で警告を緩めません。
- Code Scanning の PR コメントは放置されやすいため、SARIF upload は提供しません。
- 承認を得て finding を抑制するときは、継続的な抑制を `.github/zizmor.yaml`、単発の例外だけを該当行の `# zizmor: ignore[<rule>]` に書きます。
- `.github/zizmor.yaml` で ignore・disable・allowlist を追加するときは、そのルールを外して何を許すかを 1 行のコメントで書きます（例: `# job の name: は付けても付けなくてもよい`）。詳しい経緯は追加した PR に残します。
