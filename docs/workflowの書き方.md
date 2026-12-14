---
tags:
  - github-actions
  - guide
aliases:
  - Workflow の書き方
  - authoring-workflows
---

# Workflow の書き方

reusable workflow のパターン選び、Job 命名規則、追加手順をまとめています。check 名合成の仕組みは [AGENTS.md](../AGENTS.md) の「Job 命名規則」を参照してください。

## パターンの選び方

1 つの workflow に束ねるツール数と目的によって、次の 3 パターンから選びます。

```text
1 workflow が束ねるツール
  ├─ 1 つ
  │    → 単一ツール
  └─ 複数
       ├─ ジョブ課金を抑えたい
       │    → Preset
       └─ どのツールが落ちたか check 名で識別したい
            → Aggregator pattern
```

GitHub Actions の課金はジョブごとに分単位で切り上げられるため、1 分未満のチェックをジョブに分けると PR イベントごとの課金が積み上がります。現在提供しているのは Preset の `recommended.yaml` です。

## Job 命名規則

caller 側の job 名は、どのパターンでも呼び出すファイル名（拡張子なし）と一致させます。たとえば `recommended.yaml` を呼ぶ caller 側の job 名は `recommended` にします。dogfood 用の `_<name>.yaml` でも同じ規則を守ります。

内側 job 名はパターンごとに決め、合成された check 名が `<workflow-name> / <role>` の自然な英語になるようにします。

| パターン | reusable workflow 例 | 内側 job 名 | 合成 check 名 |
| --- | --- | --- | --- |
| 単一ツール | `pull-request.yaml` | 役割を表す動詞（`validate` / `lint` / `scan` / `build` など） | `pull-request / validate` |
| Aggregator pattern | `github-actions.yaml` | ツール名（`actionlint` / `zizmor` など）と集約用の `required` | `github-actions / actionlint`、`github-actions / required` |
| Preset | `recommended.yaml` | `required` 1 つだけ（ツールは job 内の step で直列実行） | `recommended / required` |

## Preset の設計原則

- 各チェック step には `if: ${{ !cancelled() }}` を付け、前段の失敗で後段のチェックが skip されないようにします。`always()` はキャンセル時にも動いてしまうため使いません。
- paths-filter などの条件実行は step の `if` で制御します。job 自体は常に完走するため、required check が pending で固まる問題は起きません。
- どのツールが落ちたかは job 内の step 名で識別します。合成 check 名では識別できないトレードオフを受け入れたうえで選びます。
- ツールの config やバージョンは自動発見や `latest` に頼らず、フラグや環境変数で明示します。バージョン更新で既定挙動が変わっても caller の結果を安定させるためです。
- 新しいチェックはまず Preset に step として足します。単体で呼びたい需要が出たときだけ、単一ツール workflow として切り出します。

## Aggregator pattern の設計原則

- workflow 名は対象領域や関心事を表します（例: `github-actions`、`secret-scan`）。`security` のような広すぎる名前は避けます。
- paths-filter などで条件実行する場合は、集約用の `required` job を追加し、`if: always()` と `needs.*.result` で結果をまとめます。ブランチ保護には `<aggregator> / required` だけを登録します。
- 集約 job の名前には `required` を使います（TypeScript や astral の慣例に倣います）。`success` は誤読しやすいため使いません。

## 新しい workflow の追加手順

- `.github/workflows/<name>.yaml` に `on: workflow_call:` で実体を書きます。
- 内側 job 名を [Job 命名規則](#job-命名規則) の表から決めます。
- `.github/workflows/_<name>.yaml` に dogfood CI を追加し、caller 側 job 名を `<name>` と一致させます。
- [README.md](../README.md) と [README.ja.md](../README.ja.md) に使用例を追記します。
- Conventional Commits の `feat:` でコミットすると、Release Please が minor バージョンを上げたリリース PR を自動で作成します。
