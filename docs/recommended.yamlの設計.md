---
tags:
  - github-actions
  - design
aliases:
  - recommended.yaml の設計
---

# `recommended.yaml` の設計

全リポジトリ共通のプリセット workflow である `recommended.yaml` について、各チェックの採用理由と変えてはいけない前提をまとめる。

## 構成の全体像

| チェック | 実装 | 主な狙い |
| --- | --- | --- |
| PR タイトル検証 | `nozo-commitlint`（`@nozomiishii/commitlint-config` 同梱） | caller 側に config や `node_modules` を置かず、ルールを 1 箇所で管理する |
| secretlint | `RUNNER_TEMP` で実行 | caller の `devEngines` / `engines` との衝突を避けつつ秘密情報の混入を検出する |
| actionlint | `github:kjanat/actionlint`（mise 経由） | upstream の誤検知回避と attestation 検証を揃える（詳細は [ADR](<decisions/actionlint は kjanat fork を mise の github backend で取得する.md>)） |
| zizmor | `--persona auditor` 固定（SARIF upload なし） | `informational` を含む全 finding で CI を落とし、警告放置を防ぐ |

## PR タイトル検証の制約

- 設定の正本は [nozomiishii/configs](https://github.com/nozomiishii/configs/tree/main/packages/commitlint-config) に置き、workflow 側へルールを持たない。`--config` / `-g` を渡さず同梱 config で検査する。
- `npx` ではなく mise の npm backend（`npm:@nozomiishii/commitlint-config`）で入れて実行する。caller の `devEngines` / `engines` と runner の Node バージョン差で落ちるのを防ぐため。
- mise のツール設定に `allow_low_downloads = true` を渡す。weekly download が少なく確認プロンプトで落ちるため（`MISE_YES` では抑止できない）。
- 検査対象のタイトルは event payload ではなく `gh pr view` で取る。直前の revert 変換で書き換えたタイトルを反映し、かつ `GITHUB_OUTPUT` や `${{ }}` 経由の改行注入を防ぐため。
- 既製 action は使わない。[`wagoid/commitlint-github-action`](https://github.com/wagoid/commitlint-github-action) は PR タイトル非対応で、PR タイトル対応 action（[dreampulse](https://github.com/dreampulse/action-commitlint-pull-request-title) / [lw-ci](https://github.com/lw-ci/action-conventional-pull-request)）は caller 側への config インストールを前提とするため。

## zizmor の制約

- `--persona auditor` 固定で全 finding を CI で落とし、`--min-severity` や `--no-exit-codes` で警告を緩めない。
- Code Scanning の PR コメントは放置されやすいため、SARIF upload は提供しない。
- 承認を得て finding を抑制するときは、継続的な抑制を `.github/zizmor.yaml`、one-off な例外だけを該当行の `# zizmor: ignore[<rule>]` に書く。`.github/zizmor.yaml` のコメント書式は [authoring-workflows.md](authoring-workflows.md) に従う。
