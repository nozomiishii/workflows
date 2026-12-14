---
tags:
  - github-actions
  - concurrency
  - renovate
aliases:
  - caller の concurrency group
  - github.event.action
---

# caller の concurrency group を event.action で分ける

[`recommended.yaml`](recommended.yamlの設計.md) を呼ぶ caller 側の `concurrency.group` には `${{ github.event.action }}` を含め、イベントの action ごとにキャンセル単位を分けています。

```yaml
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}-${{ github.event.action }}
  cancel-in-progress: true
```

## 選んだ理由

caller は `pull_request` の `edited`（PR タイトルや本文の編集）でも実行します。action を分けずに `${{ github.workflow }}-${{ github.ref }}` だけにすると、Renovate の PR で rebase/retry のチェックを入れたときのように、同じコミットに対して `synchronize` と `edited` が数秒差で発生した際に必須チェックが詰まります。

```text
Renovate が rebase して push（synchronize）──▶ run A 開始
  │ 数秒後にチェックを外す本文編集（edited）
  ▼
run B 開始 ──▶ 同じ group のため片方をキャンセル
                 └─ 後発の run がキャンセルされると、必須チェックが CANCELLED のまま止まる
```

どちらがキャンセルされるかは開始順と一致せず、後発の run がキャンセルされると先行 run が成功していても必須チェックが `CANCELLED` 扱いになり automerge が止まります。action ごとに group を分けることで、この競合を防いでいます。

## 見送った案

| 案 | 見送った理由 |
| --- | --- |
| `pull_request.types` から `edited` を外す | PR タイトルを修正しても再検証されず、次の push まで失敗が残るため |
| `edited` だけ条件式で別グループにする | 式が長くなり、全 caller リポジトリへ配るテンプレートとして読みにくいため |
| Renovate の本文チェックを使わない運用にする | 手作業の注意に頼ることになり、再発を防げないため |

## 注意点

- PR 作成直後に push すると、古いコミットの `opened` の run がキャンセルされずに最後まで走ります。
- push とタイトル・本文編集が重なったときは、同じコミットでチェックが 2 回完走します。
- 同じコミットで `edited` が数秒差で 2 回起きた場合は `edited` グループ内で同じ競合が起こり得るため、発生したらキャンセルされた run を再実行します。

## 見直しのタイミング

- GitHub Actions 側で同一コミットの競合キャンセル時の必須チェック判定仕様が変わったとき、または `pull_request.types` から `edited` を外せる構成に変わったときに、`${{ github.workflow }}-${{ github.ref }}` へ戻すか見直します。
