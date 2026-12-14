---
tags:
  - github-actions
  - actionlint
  - mise
aliases:
  - actionlint の kjanat fork
  - kjanat/actionlint
---

# actionlint に kjanat fork を使う

[`recommended.yaml`](recommended.yamlの設計.md) の actionlint には、upstream の `rhysd/actionlint` ではなく `kjanat/actionlint` を採用し、mise の `github` backend で取得しています。バージョンは `Setup mise` の `ACTIONLINT_VERSION` に Renovate 注釈付きで固定します。

## 選んだ理由

- upstream の `rhysd/actionlint` はリリースが止まっており、GitHub Actions に追加された parallel steps や `uses: $/path` の自己リポジトリ参照を誤検知します。`kjanat/actionlint` はこれらに対応済みで、CLI のフラグや設定ファイル形式は upstream と同じです。fork 固有の policy チェックは `.github/actionlint.yaml` で有効化しない限り動きません。
- mise の `github:kjanat/actionlint` なら既存の `Setup mise` に 1 行足すだけで導入でき、ダウンロードスクリプトの `curl | bash` を避けられます。
- mise はインストール時に GitHub API の digest で checksum と attestation を検証し、検証失敗や API エラーでインストールを止めます。

## 見送った案

### actionlint の選定

| 案 | 見送った理由 |
| --- | --- |
| upstream を継続し `-ignore` で新構文エラーを抑制する | 構文チェック全体の抑制になり範囲が広すぎるうえ、lint 抑制禁止の方針に反するため |
| upstream の `main` ブランチをソースビルドする | 対象の PR がまだマージされていないため |

### 取得方法の選定

| 案 | 見送った理由 |
| --- | --- |
| kjanat のダウンロードスクリプト + `GH_TOKEN` | attestation 検証に失敗しても stderr に出して続行する fail-open で、第三者スクリプトの `curl \| bash` も残るため |
| `gh release download` + `gh attestation verify` を直書きする | signer workflow やタグまで縛れるものの、OS・arch 判定を含む自前実装が長くなるため |
| `npx @kjanat/actionlint` | provenance を検証せず、`npx` が cwd の `package.json` を読んで caller の `devEngines` で落ちる問題が起きるため |
| `go install` | Go toolchain と毎回のコンパイルでジョブ時間が伸びるため |
| Docker container action | Linux runner 限定で、`ubuntu-slim` や macOS の self-hosted runner で動かないため |

## 注意点

- 個人メンテナの fork に依存します。
- バージョン更新は Renovate が automerge で行いますが、本リポジトリの CI は自身の workflow しか検査しません。fork の新しい既定チェックで影響が出る場合は、利用側リポジトリの更新 PR で初めて分かります（落ちた PR は automerge されません）。
- `Setup mise` は常に実行されるため、初回やキャッシュミス時は workflow 変更が無い run でも `actionlint` を取得します（2 回目以降はキャッシュや self-hosted の永続領域を使います）。
- attestation 検証はインストール時のみ実行されます。GitHub-hosted のキャッシュヒットや self-hosted の `~/.local/share/mise` に残ったバイナリは再検証されません。
- mise の検証は signer workflow を固定せず、attestation が 1 件も無いリリースでは検証をスキップします。また、`kjanat/actionlint` はリリースごとに immutable 設定の有無が異なるため、immutable でないリリースでのタグ付け替えと release workflow の再実行、ソースやビルド依存の汚染、attestation の無いリリースへの差し替えは検出できません。

## 見直しのタイミング

- upstream で対象 PR がマージ・リリースされたら、[追跡 issue #137](https://github.com/nozomiishii/workflows/issues/137) で upstream へ戻すか判断します。
- signer workflow まで検証する必要が出たら、`gh attestation verify --signer-workflow` の直書き方式へ切り替えます。
