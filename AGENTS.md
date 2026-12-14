# Repository Guidelines

全リポジトリ共通の GitHub Actions reusable workflow を管理するリポジトリ。

## ドキュメントの入口

ワークフローの書き方や設計判断の全体マップは [docs/README.md](docs/README.md) にある。

## ワークフローの 3 層構造

GitHub Actions は `.github/workflows/` 配下にサブディレクトリを持てないため、ファイル名先頭のアンダースコア数で役割を分ける。

| prefix | 層 | 例 | 役割 |
| --- | --- | --- | --- |
| なし | Library（reusable） | `recommended.yaml` | 外部 caller から `uses:` で呼ぶ公開 API（`on: workflow_call:` 必須） |
| `_` | Dogfood（self-CI） | `_recommended.yaml` | 本リポジトリ自身の PR / push で Library を `$/` で検証する caller |
| `__` | Repo-own（meta） | `__release.yaml` | 本リポジトリ運営専用の内部自動化（Release Please 等） |

## Job 命名規則

reusable workflow の check 名は `<caller-job-name> / <reusable-inner-job-name>` に合成され、branch protection の `required_status_checks` に影響する。命名ルールの詳細は [docs/workflowの書き方.md](docs/workflowの書き方.md) を参照する。
