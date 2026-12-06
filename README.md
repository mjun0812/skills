# skills

My [Agent Skills](https://agentskills.io).

[日本語README](README_ja.md)

## Skills

### [git](skills/git) / [github](skills/github)

| skill                                                                | Description                                                                                            |
| -------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| [git-commit](skills/git/git-commit)                                  | Review the current changes and commit them in Conventional Commits format                              |
| [git-fix-conflict](skills/git/git-fix-conflict)                      | Detect and resolve conflicts from merge, rebase, cherry-pick, and more                                 |
| [git-squash](skills/git/git-squash)                                  | Squash and tidy the commits on the current branch, then push with force-with-lease when needed         |
| [github-fix-ci](skills/github/github-fix-ci)                         | Analyze CI failures and fix them automatically                                                         |
| [github-issue-create](skills/github/github-issue-create)             | Verify the claims in the draft and search related issues, then create one GitHub Issue                 |
| [github-issue-polish](skills/github/github-issue-polish)             | Polish a GitHub issue until it can be implemented from the issue alone                                 |
| [github-issue-resolve](skills/github/github-issue-resolve)           | Run investigation → worktree creation → implementation → PR creation end-to-end from an issue          |
| [github-issue-update](skills/github/github-issue-update)             | Review open issues across the board and apply close / follow-up / label changes in bulk after approval |
| [github-pr-create](skills/github/github-pr-create)                   | Create a Pull Request from the current branch                                                          |
| [github-pr-fix](skills/github/github-pr-fix)                         | Detect all PR problems (conflicts, CI failures, review comments) and fix them in a git worktree        |
| [github-pr-review](skills/github/github-pr-review)                   | Review a PR with Finder/Verifier subagents and post a report and inline comments                       |
| [github-resolve-pr-comment](skills/github/github-resolve-pr-comment) | Check PR review comments, address them, and reply                                                      |
| [work-report](skills/github/work-report)                             | Report the PR, issue, review, and coding agent work done in a period as one HTML page                  |

`github-pr-create` is inspired by the [`pr` skill in mattpocock/skills](https://github.com/mattpocock/skills/tree/main/skills/engineering/pr).

### [delegation](skills/delegation)

| skill                                                      | Description                                                                     |
| ---------------------------------------------------------- | ------------------------------------------------------------------------------- |
| [claude](skills/delegation/claude)                         | Call the Claude Code CLI non-interactively for consultation or delegated work   |
| [codex](skills/delegation/codex)                           | Call the Codex CLI non-interactively for consultation or delegated work         |
| [resume-other-agent](skills/delegation/resume-other-agent) | Restore another coding agent's previous work from its session log and resume it |

### [planning](skills/planning)

| skill                                              | Description                                                                                                     |
| -------------------------------------------------- | --------------------------------------------------------------------------------------------------------------- |
| [experiment-plan](skills/planning/experiment-plan) | Refine a machine learning experiment plan through dialogue and save it                                          |
| [grill-me](skills/planning/grill-me)               | Keep questioning the user until every decision point in a plan or design is resolved                            |
| [grill-self](skills/planning/grill-self)           | Resolve every decision point through the agent's own research and self-questioning, then present a decision log |

### [review](skills/review)

| skill                                    | Description                                                                                                            |
| ---------------------------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| [self-review](skills/review/self-review) | Adversarially review your own branch changes or one commit and report only verified findings without posting to GitHub |
| [test-prune](skills/review/test-prune)   | Examine every test in the codebase and list the ones that can be deleted or merged                                     |

The `test-prune` skill is based on [catnose's post](https://x.com/catnose99/status/2098238001403113924).

### [agent-skill](skills/agent-skill)

| skill                                               | Description                                                                                         |
| --------------------------------------------------- | --------------------------------------------------------------------------------------------------- |
| [skill-review](skills/agent-skill/skill-review)     | Score the quality of an agent skill (SKILL.md) and report findings with suggested fixes             |
| [writing-skills](skills/agent-skill/writing-skills) | Create or edit a skill test-first: watch subagents fail without it, then write it until they comply |

The `writing-skills` skill is adapted from the [`writing-skills` skill in obra/superpowers v6.4.2](https://github.com/obra/superpowers/tree/v6.4.2/skills/writing-skills). Its `test-driven-development` skill is bundled under `references/` instead of being installed as a separate skill. The original is released under the MIT License, kept in `skills/agent-skill/writing-skills/LICENSE`.

### [research](skills/research)

| skill                                          | Description                                                                                                           |
| ---------------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| [deep-research](skills/research/deep-research) | Deep-research a topic with web search, present a cited Markdown note, and save it in the current directory on request |

### [writing](skills/writing)

| skill                                                               | Description                                                                |
| ------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| [cognitive-rhythm-writing](skills/writing/cognitive-rhythm-writing) | Guidelines for designing rhythm and tempo in expository writing            |
| [japanese-tech-writing](skills/writing/japanese-tech-writing)       | Writing guidelines for Japanese technical documents and book manuscripts   |
| [japanese-writing](skills/writing/japanese-writing)                 | Write or revise Japanese prose under rules chosen for the kind of document |
| [stop-ai-slop-jp](skills/writing/stop-ai-slop-jp)                   | Rewrite AI-generated Japanese into natural, readable prose                 |

The `cognitive-rhythm-writing` skill is adapted from [k16shikano's original gist](https://gist.github.com/k16shikano/eb2929f13ed19c97188393d297be8432).

The `japanese-tech-writing` skill is adapted from [k16shikano's original gist](https://gist.github.com/k16shikano/fd287c3133457c4fd8f5601d34aa817d). The original is released under the Unlicense.

The `japanese-writing` skill merges the rules of `japanese-tech-writing` and `stop-ai-slop-jp`, and draws on [nanaism/yomiyasu](https://github.com/nanaism/yomiyasu).

### [docs](skills/docs)

| skill                              | Description                                                                                                                   |
| ---------------------------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| [chat-note](skills/docs/chat-note) | Summarize research and discussion from the current conversation into a single Japanese Markdown file                          |
| [doc-sync](skills/docs/doc-sync)   | Detect and fix drift between documentation and the implementation                                                             |
| [exhtml](skills/docs/exhtml)       | Explain a concept or system as a single self-contained HTML page with a glossary, figures, and a dark/light theme             |
| [exmd](skills/docs/exmd)           | Explain a concept or system as a single GitHub-flavored Markdown page with a glossary, table of contents, and Mermaid figures |

### [tools](skills/tools)

| skill                                           | Description                                                                                           |
| ----------------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| [duckdb](skills/tools/duckdb)                   | Check the schema of record-based data files with the DuckDB CLI before aggregating or converting them |
| [ghostty-control](skills/tools/ghostty-control) | Control Ghostty windows, tabs, and terminals on macOS via AppleScript                                 |
| [wezterm-control](skills/tools/wezterm-control) | Control wezterm panes, tabs, and windows via `wezterm cli`                                            |

### Skill's Dependencies

```mermaid
flowchart LR
    github-issue-resolve --> git-commit & github-pr-create
    github-pr-create --> git-commit
    github-pr-fix --> git-fix-conflict & github-fix-ci & github-resolve-pr-comment
    cognitive-rhythm-writing --> japanese-tech-writing
    exhtml -.-> japanese-writing & japanese-tech-writing & cognitive-rhythm-writing & stop-ai-slop-jp
    exmd -.-> japanese-writing & japanese-tech-writing
```

Solid lines are required calls; dotted lines are optional calls, loaded when installed.

External tools each skill depends on are listed below. Without an optional tool, only the part that uses it is skipped. See each skill's README for details.

| Skill                       | Required                             | Optional                  |
| --------------------------- | ------------------------------------ | ------------------------- |
| `git-commit`                | `git`                                | -                         |
| `git-fix-conflict`          | `git`, `gh`                          | -                         |
| `git-squash`                | `git`, `gh`                          | -                         |
| `github-fix-ci`             | `git`, `gh`                          | -                         |
| `github-issue-create`       | `gh`                                 | -                         |
| `github-issue-polish`       | `git`, `gh`                          | -                         |
| `github-issue-resolve`      | `git`, `gh`                          | -                         |
| `github-issue-update`       | `gh`                                 | -                         |
| `github-pr-create`          | `git`, `gh`                          | -                         |
| `github-pr-fix`             | `git`, `gh`                          | -                         |
| `github-pr-review`          | `git`, `gh`, `jq`, `python3`         | -                         |
| `github-resolve-pr-comment` | `git`, `gh`                          | -                         |
| `work-report`               | `git`, `gh`, `jq`, `python3` (3.11+) | -                         |
| `claude`                    | `claude` CLI                         | -                         |
| `codex`                     | `codex` CLI                          | -                         |
| `resume-other-agent`        | `git`, `rg`, `jq`                    | -                         |
| `experiment-plan`           | -                                    | `oxfmt`                   |
| `self-review`               | `git`, `gh`, `jq`                    | `hunk`, `herdr`           |
| `skill-review`              | `shellcheck`, `shfmt`, `ruff`        | `claude` CLI, `codex` CLI |
| `writing-skills`            | -                                    | Graphviz (`dot`)          |
| `deep-research`             | `oxfmt`                              | -                         |
| `exhtml`                    | `python3`                            | -                         |
| `exmd`                      | `python3`                            | -                         |
| `duckdb`                    | `duckdb` CLI (1.5+)                  | -                         |
| `ghostty-control`           | macOS, Ghostty (1.4+)                | -                         |
| `wezterm-control`           | `wezterm` CLI                        | -                         |

### Agents

The github-pr-review and self-review skills use the following three reviewer agents defined in [agents/.apm/agents/](agents/.apm/agents/).

| Agent                                                                    | Role                                                                                                                                                                                     |
| ------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`code-reviewer-finder`](agents/.apm/agents/code-reviewer-finder.md)     | Looks across the whole change for candidate issues to resolve before it is finalized, attaching a reproduction to each, and rates the impact of the whole change as high, medium, or low |
| [`code-reviewer-claim`](agents/.apm/agents/code-reviewer-claim.md)       | Runs the validation, scope, and blast radius statements in the PR body against the real code and looks for mismatches                                                                    |
| [`code-reviewer-verifier`](agents/.apm/agents/code-reviewer-verifier.md) | Runs the code to refute each candidate from finder and claim one at a time, and attaches to each `confirmed` one whether it was reproduced and its impact                                |

Agents ship through the Claude Code plugin and through apm. They do not specify per-agent `tools` restrictions; available tools and permissions follow each runtime's configuration. In OpenCode, `mode: subagent` makes them load as subagents. With `apm install -t codex` they are converted to Codex agent format. On other install methods the skills fall back to generic subagents given the same prompts.

## Installation

- plugin: register mjun0812/skills as a plugin repository and install skills through it.
- npx skills / gh skills / apm: copy only the skills you want as plain files

See [docs/skill-distribution-comparison.md](docs/skill-distribution-comparison.md) for a detailed comparison of the five install methods.

### Claude Code plugin

```bash
# in session
/plugin marketplace add mjun0812/skills
/plugin install mjun-skills@mjun
# cli
claude plugin marketplace add mjun0812/skills
claude plugin install mjun-skills@mjun
# update
claude plugin update mjun-skills@mjun
```

### Codex plugin

```bash
codex plugin marketplace add mjun0812/skills
codex plugin add mjun-skills
codex plugin marketplace upgrade mjun
codex plugin remove mjun-skills
```

### npx skills

```bash
# Select skills and target agents interactively
npx skills add mjun0812/skills

# Install all skills
npx skills add mjun0812/skills --all
# Install specific skills
npx skills add mjun0812/skills --skill git-commit --skill github-pr-create
npx skills add mjun0812/skills --skill git-commit -a claude-code -y

# Install to the user global scope instead of the project
npx skills add mjun0812/skills --skill git-commit -g

# Update (uses skills-lock.json)
npx skills update
```

### gh skill

```bash
gh skill install mjun0812/skills

# Install all skills
gh skill install mjun0812/skills --all
# Install a specific skill with target agent and scope
gh skill install mjun0812/skills git-commit --agent claude-code --scope user
gh skill install mjun0812/skills git-commit --agent codex --scope project

# Pin to a git tag
gh skill install mjun0812/skills git-commit@v1.0.0

# Update
gh skill update
```

### [apm](https://github.com/microsoft/apm)

```bash
# Install all skills
apm install mjun0812/skills

# Install specific skills (persisted to apm.yml / apm.lock.yaml)
apm install mjun0812/skills --skill git-commit

# Install a single skill by subpath
apm install mjun0812/skills/skills/git/git-commit

# Install the reviewer agents only (use with skills installed by subpath)
apm install mjun0812/skills/agents

# Specify target harnesses
apm install mjun0812/skills -t claude,codex

# Pin to a git tag
apm install mjun0812/skills#v1.0.0

# Update
apm update
```

Since apm 0.37, apm treats this repo as a plugin for Claude Code. What gets installed into Claude Code therefore depends on how you specify the dependency and on the scope (confirmed with apm 0.38.0).

| Specification                     | project scope                                                 | user scope (`-g`)                            |
| --------------------------------- | ------------------------------------------------------------- | -------------------------------------------- |
| Whole repo                        | Registered as a plugin; skills are named `mjun-skills:<name>` | Same                                         |
| Selected by `--skill` / `skills:` | Copied into `.claude/skills/`                                 | Not installed (warns `Parked native plugin`) |
| Subpath                           | Copied into `.claude/skills/`                                 | Copied into `~/.claude/skills/`              |

To install selected skills into Claude Code with `-g`, specify each skill by subpath. A subpath install does not include the agents, so add `mjun0812/skills/agents` as well. For targets other than Claude Code, files are copied regardless of the specification.

### Removed skills

How a skill removed from this repo is handled depends on the install method.

| Method                     | Behavior                                                                          |
| -------------------------- | --------------------------------------------------------------------------------- |
| Claude Code / Codex plugin | Removed automatically on update (the whole bundle is replaced)                    |
| apm                        | Removed automatically on update (cleaned up as stale files based on the lockfile) |
| npx skills / gh skill      | Local copies remain; delete them manually                                         |

## Local testing

Symlinks to every skill are committed in `.claude/skills/` for Claude Code and `.agents/skills/` for Codex. Start either tool in this repo to try the working-tree skills.

[scripts/link_skills.py](scripts/link_skills.py) generates the symlinks. After a skill is added, removed, or renamed, the prek hook relinks the skills and stops the commit. Stage the changes and commit again. CI runs the same hook and catches missing links.

If the same skill is also installed in `~/.claude/skills/` or `~/.agents/skills/`:

- Claude Code: the user copy takes precedence, so start with `claude --setting-sources project,local`. This also skips the user CLAUDE.md, hooks, and permission settings.
- Codex: both copies are listed, so move the skill out of `~/.agents/skills/` while testing.

## Release

Releases are cut with the mise task:

```bash
mise run release 0.2.0
```

It syncs the version into `.claude-plugin/plugin.json` and `.codex-plugin/plugin.json`, commits, tags `v0.2.0`, and pushes. The tag push triggers [release.yml](.github/workflows/release.yml), which verifies that the tag matches the manifest versions and creates a GitHub Release with auto-generated notes.
