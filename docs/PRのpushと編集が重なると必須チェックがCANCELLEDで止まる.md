---
tags:
  - github-actions
  - renovate
aliases:
  - caller の concurrency 設定
  - concurrency.group
  - github.event.action
  - Renovate の rebase で automerge が止まる
---

# PR の push と編集が重なると必須チェックが CANCELLED で止まる

[`recommended.yaml`](recommended.yamlの設計.md) を呼ぶ caller 側の `concurrency.group` には `${{ github.event.action }}` を含め、push（`synchronize`）とタイトル・本文編集（`edited`）が互いをキャンセルしないように分けます。

```yaml
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}-${{ github.event.action }}
  cancel-in-progress: true
```

## なぜ同じコミットで必須チェックが CANCELLED になるか

同じコミットに `synchronize` と `edited` が短時間で重なると同一 group 内で後発の run がキャンセルされ、先行 run が成功していても必須チェック全体が `CANCELLED` 判定になるためです。caller は PR タイトル修正時にも再検証を走らせるため `pull_request` の `edited` でも動きますが、group を `${{ github.workflow }}-${{ github.ref }}` だけにすると、Renovate の PR で rebase/retry のチェックを入れたときなどにこの競合が起きます。

```text
Renovate が rebase して push（synchronize）──▶ run A 開始
  │ 数秒後にチェックを外す本文編集（edited）
  ▼
run B 開始 ──▶ 同じ group のため片方を自動キャンセル
                 └─ 後発の run がキャンセルされると、必須チェックが CANCELLED のまま止まる
```

どちらがキャンセルされるかは開始順と一致しません。後発の run がキャンセルされた時点で automerge が止まります。

## 見送った案

`edited` でのタイトル再検証とテンプレートの読みやすさを保つため、次の案は見送っています。

| 案 | 見送った理由 |
| --- | --- |
| `pull_request.types` から `edited` を外す | PR タイトルを直しても再検証されず、次の push まで失敗が残るため |
| `edited` だけ条件式で別グループにする | 式が長くなり、全リポジトリへ配る caller テンプレートとして読みにくいため |
| Renovate の本文チェックを使わない運用にする | 手作業の注意に頼ることになり、再発を防げないため |

## 注意点

action ごとに group が分かれるため、異なる種類のイベント間では自動キャンセルが働きません。

- PR 作成直後に push すると、古いコミットの `opened` の run がキャンセルされずに最後まで走ります。
  - 異なる action が別グループになっても、必須チェックの判定自体は最新コミットの結果で決まるため影響しません。
- push とタイトル・本文編集が重なったときは、同じコミットでチェックが 2 回完走します。
- 同じコミットで `edited` が数秒差で 2 回起きた場合は、同じ `edited` グループ内で競合が起こり得ます。
  - 発生したときはキャンセルされた run を手動で再実行します。

## 見直しのタイミング

前提が変わったときは、`${{ github.workflow }}-${{ github.ref }}` のシンプルな構成へ戻すか見直します。

- GitHub Actions 側で、同一コミットの競合キャンセル時の必須チェック判定仕様が変わったら見直します。
- PR タイトル検証の仕組みが変わり、`pull_request.types` から `edited` を外せる構成になったら戻します。
