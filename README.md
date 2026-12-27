# Custom Agent Skills

A personal collection of custom AI Agent Skills. Install them with `gh skill install`, or as Claude Code plugins.

## Available Skills

| Skill | Description | Depends on |
| :--- | :--- | :--- |
| `commit-it` | Commit changes following Conventional Commits, after verifying that tests pass. Supports git and Jujutsu (jj). |  |
| `create-pr` | Create a pull request with a title and description generated from the commit history, plus a big-picture diagram for structural changes. Supports git and Jujutsu (jj). | `draw-mermaid`, `mermaid-to-svg` |
| `draw-mermaid` | Draw a mermaid diagram from a natural-language intent and return source verified to parse with a vendored mermaid.js. Mainly called by other skills. |  |
| `github-attachment-upload` | Attach a local image or video to an existing GitHub issue or PR with `gh --attach`, and return its URL. |  |
| `github-resource-access` | Rules for accessing GitHub with the `gh` CLI: reads are free, writes require an explicit instruction. |  |
| `go1-27-changes` | Reference for what changed in Go 1.27, with the gotchas first, for writing or reviewing Go code. |  |
| `hwwwn` | Reference for what belongs in code, tests, commit logs, and comments (after t_wada), and how to phrase the comments. |  |
| `maint-glossary` | Create and maintain a glossary of domain terms from a requirements document, spec, or codebase. |  |
| `mermaid-to-svg` | Hand-draw a mermaid diagram as a free-layout SVG file. Mainly called by other skills. |  |
| `multirepo` | Investigate or edit multiple local repositories in parallel, one sub-agent per repository. Claude Code only. |  |
| `persona-mimic-trainer` | Train a sub-agent that mimics a specific person's decision-making and communication style, for rehearsing discussions. Runs only when invoked by its slash command. |  |
| `plan-to-issue` | Turn a finalized plan into a GitHub tracking issue with a progress checklist and a self-contained plan artifact, and keep its progress up to date. Requires gh 2.103.0+. | `draw-mermaid`, `mermaid-to-svg`, `github-resource-access` |
| `runbook-execution-support` | Support a human operator through a runbook in a GitHub issue comment: pre-checks, verification, Slack progress posts, and checklist updates. |  |
| `setup-tagpr` | Set up [tagpr](https://github.com/Songmu/tagpr) for automated releases, including GoReleaser (Go) and TypeScript/Node.js projects. |  |

## Installation

### GitHub CLI

For Claude Code, Copilot, Gemini CLI, Cursor, and other agents:

```bash
gh skill install handlename/agent-skills <skill-name>
```

This installs only the named skill. Install the skills in its "Depends on" column as well.

By default the skill goes into the current repository. Use `--agent` to choose the agent and `--scope user` to install it for all repositories.

### Claude Code plugins

This repository is also a [Claude Code plugin marketplace](https://code.claude.com/docs/en/plugin-marketplaces). Every skill is a plugin of its own, named `handlename-<skill-name>`. The skills it depends on are installed with it.

```bash
claude plugin marketplace add handlename/agent-skills
claude plugin install handlename-<skill-name>@handlename
```

A plugin skill is invoked with its plugin name as a prefix, e.g. `/handlename-commit-it:commit-it`.

A local clone works as the marketplace too: `claude plugin marketplace add /path/to/agent-skills`. Plugins from a local marketplace load in place, so edits take effect at the next session start or `/reload-plugins`.

Every plugin entry in `.claude-plugin/marketplace.json` points at the repository root (`source: "."`) and lists only its own `skills/<skill-name>/` directory, so both installation paths read the same files.

## Migration

### 0.94.0: `go1.27-changes` is now `go1-27-changes`

The old name broke the Agent Skills naming rules. Reinstall the plugin under its new name:

```bash
claude plugin uninstall handlename-go1.27-changes@handlename
claude plugin marketplace update handlename
claude plugin install handlename-go1-27-changes@handlename
```

If you used `gh skill install`, delete the old `go1.27-changes` directory and install `go1-27-changes`.

### 0.92.0: the `handlename` bundle plugin was split

Up to version 0.91.x, all skills were bundled into a single `handlename` plugin. It no longer exists. Uninstall it and install the plugins you want:

```bash
claude plugin uninstall handlename@handlename
claude plugin marketplace update handlename
claude plugin install handlename-commit-it@handlename
```

Skill names change from `handlename:<skill-name>` to `handlename-<skill-name>:<skill-name>`.
