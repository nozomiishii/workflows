---
tags:
  - github-actions
aliases:
  - Workflow の書き方
  - authoring-workflows
  - Preset
  - Aggregator pattern
---

# Workflow の書き方

reusable workflow のパターン選び、Job 命名規則、追加手順をまとめています。

## パターンの選び方

1 つの workflow に束ねるツール数と目的に応じて、3 パターンから選びます。

```text
1 workflow が束ねるツール
  ├─ 1 つ
  │    → 単一ツール
  └─ 複数
       ├─ job ごとの課金を抑えたい
       │    → Preset
       └─ どのツールが落ちたか check 名で識別したい
            → Aggregator pattern
```

GitHub Actions の課金は job ごとに分単位で切り上げられるため、1 分未満のチェックを job に分けると PR イベントごとの課金が積み上がります。現在提供しているのは Preset の [`recommended.yaml`](recommended.yamlの設計.md) と単一ツールの [`release-please.yaml`](release-please.yamlの設計.md) です。

## Job 命名規則

reusable workflow の check 名は `<caller-job-name> / <reusable-inner-job-name>` に合成されてブランチ保護の `required_status_checks` に影響するため、caller 側の job 名は呼び出すファイル名（拡張子なし）と一致させます。

| パターン | reusable workflow 例 | 内側 job 名 | 合成 check 名 |
| --- | --- | --- | --- |
| 単一ツール | `pull-request.yaml` | 役割を表す動詞（`validate` / `lint` / `scan` / `build` など） | `pull-request / validate` |
| Aggregator pattern | `github-actions.yaml` | ツール名（`actionlint` / `zizmor` など）と集約用の `required` | `github-actions / actionlint`、`github-actions / required` |
| Preset | `recommended.yaml` | `required` 1 つだけ（ツールは job 内の step で直列実行） | `recommended / required` |

- `recommended.yaml` を呼ぶ caller 側の job 名は `recommended` にします。
  - 本リポジトリ自身の検証用 workflow（[AGENTS.md](../AGENTS.md) の Dogfood 層 `_<name>.yaml`）でも同じ規則を守ります。

## Preset の設計原則

1 job 内で全チェックを安定して完走させるため、次の原則で組みます。

- 各チェック step には `if: ${{ !cancelled() }}` を付け、前段の失敗で後段のチェックが skip されないようにします。
  - `always()` はキャンセル時にも動いてしまうため使いません。
- paths-filter などの条件実行は step の `if` で制御します。
  - job 自体は常に完走するため、required check が pending で固まる問題は起きません。
- どのツールが落ちたかは job 内の step 名で識別します。
  - 合成 check 名では識別できないトレードオフを受け入れたうえで選びます。
- ツールの config やバージョンは自動発見や `latest` に頼らず、フラグや環境変数で明示します。
  - バージョン更新で既定挙動が変わっても caller の結果を安定させるためです。
- 新しいチェックはまず Preset に step として足します。
  - 単体で呼びたい需要が出たときだけ、単一ツール workflow として切り出します。

## Aggregator pattern の設計原則

複数ツールの check 名を分けつつブランチ保護の登録先を 1 つに保つため、次の原則で組みます。

- workflow 名は対象領域や関心事を表します（例: `github-actions`、`secret-scan`）。
  - `security` のような広すぎる名前は避けます。
- paths-filter などで条件実行する場合は、集約用の `required` job を追加し、ブランチ保護には `<aggregator> / required` だけを登録します。
  - `if: always()` と `needs.*.result` で各ツールの結果をまとめます。
- 集約 job の名前には `required` を使います。
  - TypeScript や astral の慣例に倣い、誤読しやすい `success` は使いません。

## 新しい workflow の追加手順

新しい reusable workflow を公開するときは、実装・検証用 workflow（Dogfood 層）・README の使用例をセットで追加します。

- `.github/workflows/<name>.yaml` に `on: workflow_call:` で実体を書きます。
- 内側 job 名を [Job 命名規則](#job-命名規則) の表から決めます。
- `.github/workflows/_<name>.yaml` に検証用 workflow を追加し、caller 側 job 名を `<name>` と一致させます。
  - リリース作成のように書き込み権限やシークレットを伴う workflow は `pull_request` ではなく `push: branches: [main]` で動かします。
- [README.md](../README.md) と [README.ja.md](../README.ja.md) に使用例を追記します。
  - 使用例の caller 側 job 名も `<name>` で書きます。
- Conventional Commits の `feat:` でコミットすると、Release Please が minor バージョンを上げたリリース PR を自動で作成します。
