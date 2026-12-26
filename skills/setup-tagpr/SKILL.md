---
name: setup-tagpr
description: Set up tagpr for automated release management in a repository. tagpr automatically creates and updates pull requests for unreleased items, tags them when merged, and creates GitHub Releases. Use this skill when users want to (1) introduce tagpr to their repository, (2) set up automated releases with tagpr, (3) configure tagpr with goreleaser for Go projects, (4) enable immutable releases with tagpr, or (5) set up release workflow for TypeScript/Node.js projects.
---

# Setup tagpr

This skill guides you through setting up [tagpr](https://github.com/Songmu/tagpr) for automated release management.

## What is tagpr?

tagpr is a GitHub Actions tool that:
- Automatically creates pull requests for pending releases
- Suggests semantic version increments based on commit history
- Tags commits when PRs merge
- Creates GitHub Releases automatically

## Prerequisites

**Token**: the workflow's own `GITHUB_TOKEN` is enough when everything after the tag runs in the tagpr workflow. Enable **Settings > Actions > General > Workflow permissions > Allow GitHub Actions to create and approve pull requests**.

A GitHub App token (or a personal access token) is needed only when the tag must start a separate workflow, because events created with `GITHUB_TOKEN` do not start other workflows. See [references/workflow-templates.md](references/workflow-templates.md#choosing-the-token).

## Setup Workflow

1. **Determine the project type**:
   - **Go project with goreleaser?** → See [references/goreleaser-integration.md](references/goreleaser-integration.md)
   - **TypeScript/Node.js project?** → Follow "TypeScript/Node.js workflow" below
   - **Other projects** → Follow "Standard workflow" below

2. **Standard workflow**:
   1. Create `.tagpr` configuration file
   2. Create GitHub Actions workflow file from the basic template

3. **TypeScript/Node.js workflow**:
   1. Create `.tagpr` configuration file with `versionFile`
   2. Create GitHub Actions workflow from the asset-upload or npm template

## Configuration Files

### .tagpr Configuration

Create `.tagpr` file at the repository root.

**Standard configuration (version from git tags only):**
```gitconfig
[tagpr]
    releaseBranch = main
    versionFile = -
    vPrefix = true
    release = true
```

For a project that keeps its version in a file, set `versionFile` to it (e.g. `versionFile = version.go`).

Use `release = draft` only when a later step attaches assets and publishes the release, as in the asset-upload template and the GoReleaser setup. Without such a step the release stays a draft.

**TypeScript/Node.js project (e.g., Obsidian plugin):**
```gitconfig
[tagpr]
    releaseBranch = main
    versionFile = manifest.json,package.json
    vPrefix = true
    changelog = true
    release = draft
    majorLabels = major
    minorLabels = minor
```

#### Configuration Options

| Option | Description | Default |
|--------|-------------|---------|
| `releaseBranch` | Target branch for releases | `main` |
| `versionFile` | File(s) containing semantic version. Use `-` for git tags only. Multiple files can be comma-separated | - |
| `vPrefix` | Whether tags include `v` prefix (e.g., `v1.2.3`) | `true` |
| `release` | GitHub Release creation: `true`, `draft`, or `false`. Use `draft` only when a later step publishes the release | `true` |
| `changelog` | Enable/disable changelog updates | `true` |
| `command` | Command that changes files for the release PR, run inside the tagpr step. Install what it needs before that step | - |
| `majorLabels` | Custom labels for major version increment | `major` |
| `minorLabels` | Custom labels for minor version increment | `minor` |
| `postVersionCommand` | Command to run after the version files are updated | - |
| `commitPrefix` | Customize commit message prefix | `[tagpr]` |

### GitHub Actions Workflow

See [references/workflow-templates.md](references/workflow-templates.md) for workflow templates.

### Goreleaser Integration

For Go projects using goreleaser, see [references/goreleaser-integration.md](references/goreleaser-integration.md).

## Version Determination

tagpr determines the next version using:

1. **Label-based**: If merged PRs have labels:
   - `major` → Major version bump
   - `minor` → Minor version bump
   - No label → Patch version bump

2. **Manual override**: On the release PR that tagpr creates, edit the version file, or add the `tagpr:major` / `tagpr:minor` label

### Release Labels (authoritative)

On an **ordinary PR**, use tagpr's built-in default label names **exactly as written below**.

| Version bump | Label to apply |
|--------------|----------------|
| Major        | `major`        |
| Minor        | `minor`        |
| Patch / fix  | *(no label)*   |

> ⚠️ Do **not** put `tagpr:major` / `tagpr:minor` on an ordinary PR. tagpr's
> defaults are `major` / `minor`, so a PR labeled that way is ignored and falls
> back to a patch bump. If `.tagpr` sets `majorLabels` / `minorLabels`, apply the
> exact names configured there.

The prefixed `tagpr:major` / `tagpr:minor` belong only to the **release PR**: tagpr adds them there itself from the merged PRs' labels, and you can add one by hand to change the proposed version.

## Verification Steps

After setup, verify by:

1. Push a commit to the release branch
2. Check that tagpr creates a release PR
3. Merge the release PR
4. Verify that a tag and a **published** (not draft) GitHub Release are created
