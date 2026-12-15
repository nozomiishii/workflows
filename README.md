# workflows

English | [日本語](README.ja.md)

<!-- Main Image -->
<br>
<div align="center">
  <img src="https://media.giphy.com/media/mvWl6BhmEOt8v4qpMH/giphy.gif" alt="flow" width="480" />
</div>
<div align="right">
  <small>via GIPHY</small>
</div>
<br>

Reusable GitHub Actions workflows shared across nozomiishii repositories.

## Available workflows

### `recommended`

A preset that runs common checks in a single `recommended / required` job. Caller repositories need no config files, `package.json`, or `node_modules`; a workflow file alone is enough.

| Check | Trigger | Description |
| --- | --- | --- |
| PR title validation | `pull_request` | Auto-formats `Revert "..."` titles and checks Conventional Commits with [`@nozomiishii/commitlint-config`](https://github.com/nozomiishii/configs/tree/main/packages/commitlint-config) |
| Secret scan | Always | Scans the repository with `@secretlint/quick-start` |
| Markdown lint | Always | Checks tracked `.md` files with [`@nozomiishii/remark-config`](https://github.com/nozomiishii/configs/tree/main/packages/remark-config), excluding `**/CHANGELOG.md` and symlinks. Honors `.remarkrc.js`, `.remarkrc.mjs`, and `.remarkignore` when present |
| Workflow lint | `pull_request` when `.github/**/*.{yaml,yml,sh}` changes | Checks syntax and audits security with `actionlint`, `shellcheck`, and `zizmor` |

Runs on `ubuntu-slim` by default. Pass `with: { runs-on: self-hosted }` for private repositories using self-hosted runners. Keep the default GitHub-hosted runner in public repositories per [GitHub's security hardening guide](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions#hardening-for-self-hosted-runners).

```yaml
name: recommended
on:
  workflow_dispatch:
  push:
    branches: [main]
  pull_request:
    types: [opened, edited, reopened, synchronize]
concurrency:
  # split by action so edited and synchronize runs on the same commit do not cancel each other
  group: ${{ github.workflow }}-${{ github.ref }}-${{ github.event.action }}
  cancel-in-progress: true
permissions: {}
jobs:
  recommended:
    permissions:
      contents: read # actions/checkout
      pull-requests: write # write: format revert PR titles, read: fetch PR titles and changed files
      actions: read # required by zizmor persona audits
    uses: nozomiishii/workflows/.github/workflows/recommended.yaml@<sha> # vX.Y.Z
```

## Versioning

Releases follow [Conventional Commits](https://www.conventionalcommits.org/) and [Release Please](https://github.com/googleapis/release-please). Pin callers by commit SHA with the tag name in a trailing comment so Renovate opens update PRs.

```yaml
uses: nozomiishii/workflows/.github/workflows/recommended.yaml@<sha> # v4.0.0
```

## Docs

Design principles and per-tool constraints are documented in [docs/README.md](docs/README.md) (Japanese).

## License

MIT
