---
tags:
  - github-actions
aliases:
  - recommended.yaml の設計
  - nozo-commitlint
  - secretlint
  - remark
  - "@nozomiishii/remark-config"
  - shellcheck
  - zizmor
  - .github/zizmor.yaml
---

# `recommended.yaml` の設計

全リポジトリ共通のチェックを 1 ジョブの `recommended / required` で直列実行するプリセット。呼び出し側の caller リポジトリに設定ファイルや `package.json`・`node_modules` が無くてもそのまま動く前提で作る。caller 側の `concurrency` は [PR の push と編集が重なると必須チェックが CANCELLED で止まる](PRのpushと編集が重なると必須チェックがCANCELLEDで止まる.md) に合わせる。

| チェック | 実行タイミング | ツール・設定 |
| --- | --- | --- |
| PR タイトル検証 | `pull_request` | Revert タイトル変換 + `nozo-commitlint` |
| 秘密情報スキャン | 常時 | `@secretlint/quick-start` |
| Markdown 検証 | 常時 | `remark-cli` + [`@nozomiishii/remark-config`](https://github.com/nozomiishii/configs/tree/main/packages/remark-config) |
| workflow 構文検証 | `pull_request` で `.github/**/*.{yaml,yml,sh}` 変更時 | `kjanat/actionlint` と `shellcheck` |
| workflow 監査 | `pull_request` で `.github/**/*.{yaml,yml,sh}` 変更時 | `zizmor --persona auditor` |

actionlint の選定理由は [actionlint の構成](actionlintの構成.md) に切り出している。

## 一時ファイルを workspace の外へ逃がす構造

スクリプトと一時依存はすべて workspace の外に置き、caller リポジトリへ一時ファイルを書き込まない。

reusable workflow の実行時に checkout されるのは caller リポジトリであり、`nozomiishii/workflows` 自身のファイルは workspace に存在しない。caller の `package.json` に `devEngines` や `engines` があると、workspace 内で `npx` を叩いた時点で Node やパッケージマネージャの不一致で落ちる。

```text
RUNNER_TEMP/
  ├─ workflows/.github/   ← job.workflow_sha から展開した scripts/*.sh と zizmor.yaml
  └─ (npx 実行場所)       ← caller の package.json を踏まずに npm パッケージを解決

workspace の親ディレクトリ/
  ├─ node_modules         ← remark 実行中のみ張るシンボリックリンク
  └─ .remarkrc.mjs        ← caller に設定が無いときの既定プリセット

workspace/                ← caller リポジトリ
```

- `nozomiishii/workflows` のスクリプトと共有設定は、`job.workflow_repository` と `job.workflow_sha` から `RUNNER_TEMP/workflows` へ tarball を展開して使う。
  - `actions/checkout` は `path` の指定先が `$GITHUB_WORKSPACE` 配下に限られ、`secretlint` や `zizmor` の走査対象に混ざるため使わない。
- ツールバージョンは `recommended.yaml` の `env:` で固定して `.github/scripts/*.sh` へ渡す。
  - Renovate のカスタム正規表現が `.github/workflows/*.yaml` を追跡対象にしているため。

## PR タイトル検証の制約

[`@nozomiishii/commitlint-config`](https://github.com/nozomiishii/configs/tree/main/packages/commitlint-config) に同梱された設定をそのまま使い、caller 側に `commitlint.config.ts` を要求しない。

- `nozo-commitlint` は mise の npm backend で入れ、`--config` を渡さずに実行する。
  - `allow_low_downloads = true` を必ず付ける。未指定だとダウンロード数の確認プロンプトで止まり、`MISE_YES` でも抑止できない。
- タイトルはイベント payload ではなく `gh pr view` で取得する。
  - 直前の `Revert "..."` から `revert: "..."` への自動変換結果を反映し、`${{ }}` 展開による改行注入も防ぐ。
- 既製 action は使わない。
  - [`wagoid/commitlint-github-action`](https://github.com/wagoid/commitlint-github-action) は PR タイトルに非対応で、[`dreampulse/action-commitlint-pull-request-title`](https://github.com/dreampulse/action-commitlint-pull-request-title) と [`lw-ci/action-conventional-pull-request`](https://github.com/lw-ci/action-conventional-pull-request) は caller 側への設定配置を要求する。

## Markdown 検証の制約

caller 側に設定ファイルや `node_modules` が無くても動き、`.remarkrc.js` や `.remarkrc.mjs` によるルール上書きもそのまま効く構造にする。

- `git ls-files` で Git 管理下の全 `.md` を対象にし、Release Please 生成の `**/CHANGELOG.md` とシンボリックリンクは除外する。
  - PR の変更差分だけに絞らないのは、Renovate による workflow 更新 PR 自体でリポジトリ全体の既存違反を検知するため。
- `RUNNER_TEMP` の `npx --package` で `remark-cli` と `@nozomiishii/remark-config` を同じ `node_modules` に揃え、workspace の親へリンクする。
  - mise の npm backend はパッケージごとに `node_modules` が分かれるため、ESM の `import` 解決には使えない。
- `--rc-path` は渡さず、親ディレクトリの `.remarkrc.mjs` をフォールバックにする。
  - `--rc-path` を付けると caller のサブフォルダ `.remarkrc.js` で無効化したルールまで再適用されてしまう。
  - caller の設定ファイルから参照できるのは `@nozomiishii/remark-config` のエクスポートのみで、caller の `devDependencies` はインストールしない。
  - caller の `package.json` が `"type": "commonjs"` の場合に上書き設定を置くときは `.remarkrc.mjs` を使う。
- `--silently-ignore` を付けて実行する。
  - `.remarkignore` 対象ファイルを引数に渡したときにエラーで落ちるのを防ぐ。

## zizmor の制約

全指摘を CI で確実に落とし、抑制するときだけ意図が追える形で残す。

- `--persona auditor` 固定で実行し、`--min-severity` や `--no-exit-codes` で警告を緩めない。
  - PR コメントが放置されやすい SARIF upload も使わない。
- caller に `.github/zizmor.yaml` が無ければ `RUNNER_TEMP/workflows/.github/zizmor.yaml` を使う。
- 承認を得て抑制するときは、継続的なものを `.github/zizmor.yaml`、単発の例外だけを該当行の `# zizmor: ignore[<rule>]` に書く。
  - `.github/zizmor.yaml` では何を許すかを 1 行コメントで添える。
