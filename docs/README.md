---
tags:
  - index
  - github-actions
aliases:
  - ドキュメント一覧
  - workflows docs
---

# ドキュメント一覧

このディレクトリには、`nozomiishii/workflows` のワークフロー設計や技術判断を、1 ノート＝1 トピックでまとめています。

## 設計

- [Workflow の書き方](workflowの書き方.md): パターンの選び方、Job 命名規則、新しい workflow の追加手順
- [recommended.yaml の設計](recommended.yamlの設計.md): 共通プリセットの各チェック構成と変えてはいけない前提

## 個別の判断

- [actionlint に kjanat fork を使う](actionlintにkjanat-forkを使う.md): upstream ではなく fork を選び、mise の github backend で取得する理由と注意点
- [caller の concurrency group を event.action で分ける](callerのconcurrency-groupをevent-actionで分ける.md): `synchronize` と `edited` の競合によるキャンセル詰まりを防ぐ設計
