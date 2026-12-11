---
tags:
  - github-actions
  - lint
  - security
aliases:
  - Lint・監査の方針
---

# Lint / 監査の方針

## PR タイトル検証

`recommended.yaml` の PR title 検証は、`@nozomiishii/commitlint-config` の `nozo-commitlint` に PR タイトルを流すだけで、type / scope / subject のルールを workflow 側に持たない。CLI は `--config` / `-g` を渡さない限り同梱 config だけで検査するため、caller repo には `commitlint.config.ts` も `package.json` も要らない。ルールの変更は [nozomiishii/configs](https://github.com/nozomiishii/configs/tree/main/packages/commitlint-config) の 1 箇所で完結する。

CLI は mise の npm backend（`npm:@nozomiishii/commitlint-config`）で install し、PATH の `nozo-commitlint` を直接実行する。npx で caller repo の cwd から binary を解決すると、caller の devEngines / engines が runner の Node と一致しない repo で lint 前に落ちるため。

`@nozomiishii/commitlint-config` は weekly download が少なく、mise 既定の installer（aube）のダウンロード数ゲートに掛かる。runner ではその確認プロンプトが `user aborted` になって install が失敗するため、tool options で `allow_low_downloads = true` を渡す。`MISE_YES` では抑止できない。

検証するタイトルは event payload ではなく `gh pr view` で取る。直前の revert 変換 step が `GITHUB_TOKEN` でタイトルを書き換えても workflow は再発火せず payload が古いままになるため。タイトルを `GITHUB_OUTPUT` や `${{ }}` に通さないので、改行入りタイトルによる output 注入も成立しない。

既製 action は使わない。[`wagoid/commitlint-github-action`](https://github.com/wagoid/commitlint-github-action) は commit しか lint できず PR タイトルに使えない。PR タイトル対応の action（[dreampulse](https://github.com/dreampulse/action-commitlint-pull-request-title) / [lw-ci](https://github.com/lw-ci/action-conventional-pull-request)）は shareable config を caller repo に install する前提で、`node_modules` を持たない repo でも動く現行設計を崩す。

## actionlint

`recommended.yaml` の actionlint は upstream の rhysd/actionlint ではなく、fork の [kjanat/actionlint](https://github.com/kjanat/actionlint) を Setup mise step の `github:kjanat/actionlint` で取得する。fork を選んだ理由、取得方法の選定、attestation 検証で検出できる範囲、upstream へ戻す条件は [ADR](<decisions/actionlint は kjanat fork を mise の github backend で取得する.md>) を参照する。

## zizmor

`recommended.yaml` 内の zizmor は `--persona auditor` 固定で、`--min-severity` / `--no-exit-codes` は使わない。結果として、`informational` を含むあらゆる severity の finding で CI が赤くなる。

これは警告放置を構造的に防ぐための意図的な方針。GitHub Advanced Security の SARIF upload パスは提供しない（Code Scanning の PR comment は triage されずに放置されやすいため）。

### finding が出たら

必ず対応を決め、スルーしない。選択肢は 2 つ。

- 修正する（推奨）: finding の原因を直接修正する。
- 明示的に ignore する（承認が必要）:
  - 継続的な ignore: `.github/zizmor.yaml` にルールを追加する（何を許すかをコメントに 1 行で書き、理由は PR に残す）。
  - one-off な ignore: 該当行に `# zizmor: ignore[<rule>]` inline コメント（例外的用途のみ）。

caller 側（他 repo）でも同じ方針を推奨する（README に記載）。ignore / disable のコメント書式は [authoring-workflows.md](authoring-workflows.md) を参照する。
