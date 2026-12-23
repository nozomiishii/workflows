---
tags:
  - github-actions
aliases:
  - recommended.yaml の設計
  - commitlint
  - secretlint
  - remark
  - "@nozomiishii/config"
  - shellcheck
  - zizmor
  - .github/zizmor.yaml
---

# `recommended.yaml` の設計

全リポジトリ共通のチェックを 1 ジョブの `recommended / required` で直列実行するプリセット。呼び出し側の caller リポジトリに設定ファイルや `package.json`・`node_modules` が無くてもそのまま動く前提で作る。caller 側の `concurrency` は [PR の push と編集が重なると必須チェックが CANCELLED で止まる](PRのpushと編集が重なると必須チェックがCANCELLEDで止まる.md) に合わせる。

| チェック | 実行タイミング | ツール・設定 |
| --- | --- | --- |
| PR タイトル検証 | `pull_request` | Revert タイトル変換 + `@commitlint/cli` + [`@nozomiishii/config/commitlint`](https://github.com/nozomiishii/config) |
| 秘密情報スキャン | 常時 | `@secretlint/quick-start` |
| Markdown 検証 | 既定で常時 | `remark-cli` + [`@nozomiishii/config/remark`](https://github.com/nozomiishii/config) |
| workflow 構文検証 | `pull_request` で `.github/**/*.{yaml,yml,sh}` 変更時 | `kjanat/actionlint` と `shellcheck` |
| workflow 監査 | `pull_request` で `.github/**/*.{yaml,yml,sh}` 変更時 | `zizmor --persona auditor` |

actionlint の選定理由は [actionlint の構成](actionlintの構成.md) に切り出している。

## 一時ファイルを workspace の外へ逃がす構造

スクリプトと一時依存はすべて workspace の外に置き、caller リポジトリへ一時ファイルを書き込まない。

reusable workflow の実行時に checkout されるのは caller リポジトリであり、`nozomiishii/workflows` 自身のファイルは workspace に存在しない。caller の `package.json` に `devEngines` や `packageManager` があると、workspace 内で `pnpm dlx` を叩いた時点で Node やパッケージマネージャの不一致で落ちる。

```text
RUNNER_TEMP/
  ├─ workflows/.github/   ← job.workflow_sha から展開した scripts/*.sh と zizmor.yaml
  └─ (pnpm dlx 実行場所)   ← caller の package.json を踏まずに npm パッケージを解決

workspace の親ディレクトリ/
  ├─ node_modules         ← remark 実行中のみ張るシンボリックリンク
  └─ .remarkrc.js         ← caller に設定が無いときの既定プリセット

workspace/                ← caller リポジトリ
```

- `nozomiishii/workflows` のスクリプトと共有設定は、`job.workflow_repository` と `job.workflow_sha` から `RUNNER_TEMP/workflows` へ tarball を展開して使う。
  - `actions/checkout` は `path` の指定先が `$GITHUB_WORKSPACE` 配下に限られ、`secretlint` や `zizmor` の走査対象に混ざるため使わない。
- ツールバージョンは `recommended.yaml` の `env:` で固定して `.github/scripts/*.sh` へ渡す。
  - Renovate のカスタム正規表現が `.github/workflows/*.yaml` を追跡対象にしているため。

## PR タイトル検証

[`@nozomiishii/config/commitlint`](https://github.com/nozomiishii/config) をそのまま使い、caller 側に `commitlint.config.ts` を要求しない。

- `RUNNER_TEMP` の `pnpm dlx --package` で `@commitlint/cli` と `@nozomiishii/config` を解決し、`--config` で `@nozomiishii/config/dist/commitlint/index.js` を明示指定して実行する。
  - `env -u GH_TOKEN` と `PNPM_CONFIG_IGNORE_SCRIPTS=true` でトークンと lifecycle script を隔離する。`pnpm` は標準で `strict-peer-dependencies: false` のため、Renovate による CLI と設定パッケージの更新順ズレでもレガシーフラグなしで実行できる。
- タイトルはイベント payload ではなく `gh pr view` で取得する。
  - 直前の `Revert "..."` から `revert: "..."` への自動変換結果を反映し、`${{ }}` 展開による改行注入も防ぐ。
- 既製 action は使わない。
  - [`wagoid/commitlint-github-action`](https://github.com/wagoid/commitlint-github-action) は PR タイトルに非対応で、[`dreampulse/action-commitlint-pull-request-title`](https://github.com/dreampulse/action-commitlint-pull-request-title) と [`lw-ci/action-conventional-pull-request`](https://github.com/lw-ci/action-conventional-pull-request) は caller 側への設定配置を要求する。

## Markdown 検証

caller 側に設定ファイルや `node_modules` が無くても動き、`.remarkrc.js` によるルール上書きもそのまま効く構造にする。

- `git ls-files` で Git 管理下の全 `.md` を対象にし、シンボリックリンクは除外する。
  - PR の変更差分だけに絞らないのは、Renovate による workflow 更新 PR 自体でリポジトリ全体の既存違反を検知するため。
- `RUNNER_TEMP` の `pnpm dlx --package` で `remark-cli` と `@nozomiishii/config` を同じ `node_modules` に揃え、workspace の親へリンクする。
  - mise の npm backend はパッケージごとに `node_modules` が分かれるため、ESM の `import` 解決には使えない。
  - `PNPM_CONFIG_IGNORE_SCRIPTS=true` で lifecycle script の実行を防ぎ、`pnpm` 標準の `strict-peer-dependencies: false` により peer 依存の更新順ズレでもレガシーフラグなしで実行できる。
- `--rc-path` は渡さず、親ディレクトリの `.remarkrc.js` をフォールバックにする。
  - `--rc-path` を付けると caller のサブフォルダ `.remarkrc.js` で無効化したルールまで再適用されてしまう。
  - caller の `.remarkrc.js` から参照できるのは `@nozomiishii/config/remark` のエクスポートのみで、caller の `devDependencies` はインストールしない。
- `--silently-ignore` を付けて実行する。
  - `.remarkignore` 対象ファイルを引数に渡したときにエラーで落ちるのを防ぐ。
- `inputs.remark`（既定 `true`）で無効化できる。
  - 未公開のローカル remark プリセットを自前ワークフローで検査するリポジトリでは `remark: false` を指定し、二重実行や未公開パッケージの解決失敗を防ぐ。

## zizmor

全指摘を CI で確実に落とし、抑制するときだけ意図が追える形で残す。

- `--persona auditor` 固定で実行し、`--min-severity` や `--no-exit-codes` で警告を緩めない。
  - PR コメントが放置されやすい SARIF upload も使わない。
- caller に `.github/zizmor.yaml` が無ければ `RUNNER_TEMP/workflows/.github/zizmor.yaml` を使う。
- 承認を得て抑制するときは、継続的なものを `.github/zizmor.yaml`、単発の例外だけを該当行の `# zizmor: ignore[<rule>]` に書く。
  - `.github/zizmor.yaml` では何を許すかを 1 行コメントで添える。
