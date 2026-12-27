# GoReleaser Integration with tagpr

tagpr creates a **draft** GitHub Release with the title and notes. GoReleaser then builds the binaries, uploads them to that draft, and publishes it.

The draft matters when the repository uses GitHub's immutable releases: a published release accepts no more assets, so publishing has to be the last step.

## Required Configuration

### .tagpr

```gitconfig
[tagpr]
    releaseBranch = main
    versionFile = version.go
    vPrefix = true
    release = draft
```

Set `versionFile = -` to use git tags only, without a version file.

### .goreleaser.yaml

`use_existing_draft` (GoReleaser v2.5 or later) makes GoReleaser reuse tagpr's draft instead of creating another release.

```yaml
version: 2

builds:
  - main: ./cmd/myapp
    env:
      - CGO_ENABLED=0
    goos:
      - linux
      - darwin
      - windows
    goarch:
      - amd64
      - arm64

archives:
  - formats: [tar.gz]
    format_overrides:
      - goos: windows
        formats: [zip]

checksum:
  name_template: "checksums.txt"

release:
  use_existing_draft: true
```

## Recommended: One Workflow

Run GoReleaser in the tagpr job. It needs no token besides `GITHUB_TOKEN`, and the draft always exists when GoReleaser starts.

```yaml
# .github/workflows/tagpr.yml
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
          fetch-depth: 0
          persist-credentials: false

      - id: tagpr
        uses: Songmu/tagpr@v1
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}

      - uses: actions/setup-go@v7
        if: steps.tagpr.outputs.tag != ''
        with:
          go-version-file: go.mod

      - uses: goreleaser/goreleaser-action@v7
        if: steps.tagpr.outputs.tag != ''
        with:
          version: "~> v2"
          args: release --clean
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          GORELEASER_CURRENT_TAG: ${{ steps.tagpr.outputs.tag }}
```

`fetch-depth: 0` gives GoReleaser the full git history.

## Alternative: Separate Release Workflow

Choose this to give the release its own permissions, or to have the release PR's own checks run without manual approval. It has two extra requirements:

- tagpr must push the tag with a token that can start other workflows. Use the tagpr workflow in [workflow-templates.md](workflow-templates.md#tagpr-with-a-github-app-token).
- tagpr pushes the tag *before* it creates the draft, so the release workflow has to wait for the draft.

```yaml
# .github/workflows/release.yml
name: release
on:
  push:
    tags:
      - "v[0-9]+.[0-9]+.[0-9]+"

permissions:
  contents: write

jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
        with:
          fetch-depth: 0
          persist-credentials: false

      - name: Wait for tagpr's draft release
        env:
          GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
          GH_REPO: ${{ github.repository }}
        run: |
          for _ in $(seq 30); do
            gh release view "$GITHUB_REF_NAME" >/dev/null 2>&1 && exit 0
            sleep 5
          done
          echo "no release found for $GITHUB_REF_NAME" >&2
          exit 1

      - uses: actions/setup-go@v7
        with:
          go-version-file: go.mod

      - uses: goreleaser/goreleaser-action@v7
        with:
          version: "~> v2"
          args: release --clean
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

## Troubleshooting

| Symptom | Cause | Solution |
|---|---|---|
| GoReleaser creates a separate release | `use_existing_draft: true` is missing, or GoReleaser started before the draft existed | Add the setting; in a separate workflow, wait for the draft as above |
| GoReleaser fails because the release is immutable | `release = draft` is missing in `.tagpr`, so tagpr published the release at once | Set `release = draft` |
| The tag is pushed but the separate release workflow does not run | tagpr used `GITHUB_TOKEN`, whose events do not start other workflows | Use a GitHub App token, or move to the single workflow |
