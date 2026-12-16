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

Shared GitHub Actions workflows.

## Workflows

### `recommended`

Runs common checks in a single job (`recommended / required`). Caller repositories need no config files, `package.json`, or `node_modules`; adding the YAML below is enough.

| Target | Trigger | Description |
| --- | --- | --- |
| PR title | `pull_request` | Auto-formats `Revert "..."` titles and checks Conventional Commits with [`@nozomiishii/commitlint-config`](https://github.com/nozomiishii/configs/tree/main/packages/commitlint-config) |
| Secrets | Always | Scans the repository with `@secretlint/quick-start` |
| Markdown | Always | Checks tracked `.md` files (excluding symlinks and `CHANGELOG.md`) with [`@nozomiishii/remark-config`](https://github.com/nozomiishii/configs/tree/main/packages/remark-config). Honors `.remarkrc.js` and `.remarkignore` when present |
| Workflows | `pull_request` (when `.github/**/*.{yaml,yml,sh}` changes) | Checks syntax and audits security with `actionlint`, `shellcheck`, and `zizmor` |

Runs on `ubuntu-slim` by default. Specify `with: { runs-on: self-hosted }` in private repositories using self-hosted runners. Do not use self-hosted runners in public repositories per [GitHub's security hardening guide](https://docs.github.com/en/actions/security-for-github-actions/security-guides/security-hardening-for-github-actions#hardening-for-self-hosted-runners); keep the default runner instead.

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

Design and the rationale behind each check are documented in [docs/README.md](docs/README.md) (Japanese).

## License

MIT
