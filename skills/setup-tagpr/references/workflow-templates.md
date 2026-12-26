# GitHub Actions Workflow Templates for tagpr

Every template runs on pushes to the release branch. If that branch is not `main`, change `branches` in the workflow and `releaseBranch` in `.tagpr` together.

## Choosing the Token

| Token | Use when |
|---|---|
| `GITHUB_TOKEN` (default) | Everything after the tag runs in the tagpr workflow, conditioned on `steps.tagpr.outputs.tag` |
| GitHub App installation token | A separate workflow must start from the tag, or checks on the release PR must run without manual approval |

Events created with `GITHUB_TOKEN` do not start other workflows. A personal access token also lifts that limit, but it is long-lived, so prefer a GitHub App token.

With `GITHUB_TOKEN`, also enable **Settings > Actions > General > Workflow permissions > Allow GitHub Actions to create and approve pull requests**.

## Basic tagpr Workflow

For projects that need only the tag and the GitHub Release. Pair it with `release = true` in `.tagpr`: nothing here publishes a draft.

```yaml
name: tagpr
on:
  push:
    branches:
      - main

permissions:
  contents: write
  pull-requests: write
  issues: read

jobs:
  tagpr:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          persist-credentials: false
      - uses: Songmu/tagpr@v1
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

### tagpr Outputs

| Output | Description |
|--------|-------------|
| `tag` | The created tag (empty if no tag was created) |
| `pull_request` | JSON-formatted PR information |
| `base_tag` | The previous tag (empty for the first release) |

A retried run can return an existing tag, so make the steps conditioned on `tag` safe to repeat.

## tagpr with Asset Upload (TypeScript/Node.js)

For projects that build and upload release assets. Pair it with `release = draft`: the last step publishes the release once every asset is attached. Replace the `steps` of the basic workflow:

```yaml
    steps:
      - uses: actions/checkout@v7
        with:
          persist-credentials: false

      - id: tagpr
        uses: Songmu/tagpr@v1
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}

      - uses: actions/setup-node@v7
        if: steps.tagpr.outputs.tag != ''
        with:
          node-version: lts/*

      - name: Build
        if: steps.tagpr.outputs.tag != ''
        run: |
          npm ci
          npm run build

      - name: Upload assets and publish the release
        if: steps.tagpr.outputs.tag != ''
        env:
          GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          TAG: ${{ steps.tagpr.outputs.tag }}
        run: |
          gh release upload "$TAG" dist/* --clobber
          gh release edit "$TAG" --draft=false
```

## tagpr with npm Publishing

Pair it with `release = true`. Append these to the `steps` of the basic workflow, and add `id: tagpr` to its tagpr step:

```yaml
      - uses: actions/setup-node@v7
        if: steps.tagpr.outputs.tag != ''
        with:
          node-version: lts/*
          registry-url: "https://registry.npmjs.org"

      - name: Publish to npm
        if: steps.tagpr.outputs.tag != ''
        env:
          NODE_AUTH_TOKEN: ${{ secrets.NPM_TOKEN }}
        run: |
          npm ci
          npm run build --if-present
          npm publish
```

## tagpr with a GitHub App Token

For starting a separate, tag-triggered workflow. Create a GitHub App with **Contents: Read and write**, **Pull requests: Read and write**, and **Issues: Read-only**, install it on the repository, and store its client ID and private key as the secrets `CLIENT_ID` and `PRIVATE_KEY`.

```yaml
name: tagpr
on:
  push:
    branches:
      - main

permissions:
  contents: read

jobs:
  tagpr:
    runs-on: ubuntu-latest
    steps:
      - id: app-token
        uses: actions/create-github-app-token@v3
        with:
          client-id: ${{ secrets.CLIENT_ID }}
          private-key: ${{ secrets.PRIVATE_KEY }}
          permission-contents: write
          permission-pull-requests: write
          permission-issues: read

      - uses: actions/checkout@v7
        with:
          token: ${{ steps.app-token.outputs.token }}
          persist-credentials: false

      - uses: Songmu/tagpr@v1
        env:
          GITHUB_TOKEN: ${{ steps.app-token.outputs.token }}
```

The other workflow then starts with:

```yaml
on:
  push:
    tags:
      - "v[0-9]+.[0-9]+.[0-9]+"
```

For a full example with GoReleaser, see [goreleaser-integration.md](goreleaser-integration.md#alternative-separate-release-workflow).

## GitHub Enterprise

Use `GH_ENTERPRISE_TOKEN` instead of `GITHUB_TOKEN`:

```yaml
- uses: Songmu/tagpr@v1
  env:
    GH_ENTERPRISE_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```
