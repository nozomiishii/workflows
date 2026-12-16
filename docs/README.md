---
tags:
  - index
  - github-actions
aliases:
  - ドキュメント一覧
  - workflows docs
---

# ドキュメント一覧

`nozomiishii/workflows` の設計と各チェックの判断理由を、1 ノート 1 話題でまとめる。

- [Workflow の書き方](workflowの書き方.md): パターンの選び方、Job 命名規則、新しい workflow の追加手順
- [recommended.yaml の設計](recommended.yamlの設計.md): 共通プリセットの構成と各チェックの仕組み
- [release-please.yaml の設計](release-please.yamlの設計.md): Release Please 実行と `CHANGELOG.md` 自動整形の構成
- [actionlint の構成](actionlintの構成.md): `kjanat/actionlint` の採用理由、mise による検証取得、見直し条件
- [PR の push と編集が重なると必須チェックが CANCELLED で止まる](PRのpushと編集が重なると必須チェックがCANCELLEDで止まる.md): caller の `concurrency.group` を `event.action` で分ける理由と注意点
