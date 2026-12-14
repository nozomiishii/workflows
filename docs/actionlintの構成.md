---
tags:
  - github-actions
  - actionlint
aliases:
  - kjanat/actionlint
  - rhysd/actionlint の誤検知
  - "github:kjanat/actionlint"
---

# actionlint の構成

[`recommended.yaml`](recommended.yamlの設計.md) の actionlint には [kjanat/actionlint](https://github.com/kjanat/actionlint) を採用し、mise の `github` backend で checksum と attestation を検証して取得しています。

## kjanat/actionlint を採用する理由

upstream の [rhysd/actionlint](https://github.com/rhysd/actionlint) による新構文の誤検知を避けつつ、既存の CLI や設定形式をそのまま維持するためです。

- `rhysd/actionlint` はリリースが止まっており、parallel steps や `uses: $/path` の自己リポジトリ参照に対応する PR も未マージ（open）のままです。
  - caller リポジトリがこれらの新構文を使うと、`recommended / required` が誤検知で失敗します。
- `kjanat/actionlint` は該当 PR 相当を取り込んでおり、CLI や設定形式も upstream と同じまま使えます。
  - fork 固有の policy チェックは `.github/actionlint.yaml` で明示的に有効化しない限り動きません。
  - 一方で、`matrix` 値の YAML tag や `on.schedule` の IANA timezone など、upstream に無い既定有効のチェックが一部追加されています。

## mise の github backend で取得する理由

外部のダウンロードスクリプトを実行せず、既存の mise 管理に揃えて検証付きで導入するためです。

- 既存の `Setup mise` に `github:kjanat/actionlint` を 1 行足すだけで導入できます。
  - バージョンは `Setup mise` の `ACTIONLINT_VERSION` に Renovate 注釈付きで固定します。
  - ダウンロードスクリプトの `curl | bash` を避けられます。
- インストール時に GitHub API の digest で checksum と attestation を検証し、検証失敗や API エラーで停止します。
  - API エラー時は mise の既定設定 `provenance_api_failures_fatal = true` によりインストール失敗になります。

## 見送った配布元

lint 抑制禁止の方針を守り、リリース済みのバイナリを使うため、upstream の継続利用は見送っています。

| 案 | 見送った理由 |
| --- | --- |
| upstream を継続し `-ignore` でエラーを抑制する | 構文チェック全体の抑制になり範囲が広すぎるうえ、lint 抑制禁止の方針に反するため |
| upstream の `master` ブランチをソースビルドする | parallel steps や `uses: $/path` に対応する PR がまだマージされていないため |

## 見送った取得方法

検証の厳密さ、実行時間、runner 互換性のバランスから、次の取得方法は見送っています。

| 案 | 見送った理由 |
| --- | --- |
| kjanat のダウンロードスクリプト + `GH_TOKEN` | attestation 検証に失敗しても未検証のまま続行してしまい、第三者スクリプトの `curl \| bash` も残るため |
| `gh release download` + `gh attestation verify` の直書き | signer workflow やタグまで縛れるものの、OS・arch 判定を含む自前実装が長くなるため |
| `npx @kjanat/actionlint` | provenance を検証せず、`npx` が cwd の `package.json` を読んで caller の `devEngines` で落ちるため |
| `go install` | Go toolchain の導入と毎回のコンパイルでジョブ時間が伸び、個人ドメイン `actionlint.kjanat.dev` への依存も増えるため |
| Docker container action | Linux runner 限定で、`ubuntu-slim` や macOS の self-hosted runner で動かないため |

## 注意点

fork への依存と mise の検証範囲には、次の制約があります。

- 個人メンテナの fork に依存します。
- fork の新しい既定有効チェックによる影響は、利用側リポジトリの Renovate PR で初めて検知される場合があります。
  - 本リポジトリのバージョン更新は Renovate が自動でマージし、本リポジトリの CI は自身の workflow しか検査しないためです（影響が出て落ちた利用側 PR は自動マージされません）。
- 初回やキャッシュミス時は、workflow の変更が無い run でも `Setup mise` で `actionlint` を取得します。
  - 2 回目以降はキャッシュや self-hosted runner の永続領域を使います。
- attestation 検証は新規インストール時のみ実行されます。
  - キャッシュヒット時や self-hosted runner の `~/.local/share/mise` に残ったバイナリは再検証されません。
- mise の検証は signer workflow を固定せず、attestation が 1 件も無いリリースでは検証をスキップします。
  - `kjanat/actionlint` はリリースごとに immutable 設定の有無が異なるため、immutable でないリリースでのタグ付け替えと release workflow の再実行、ソースやビルド依存の汚染、attestation の無いリリースへの差し替えは検出できません。

## 見直しのタイミング

upstream の再開や検証要件の変化があったときに構成を見直します。

- upstream で対象 PR がマージ・リリースされたら、[追跡 issue #137](https://github.com/nozomiishii/workflows/issues/137) で upstream へ戻すか判断します。
- signer workflow まで検証する必要が出たら、`gh attestation verify --signer-workflow` の直書き方式へ切り替えます。
