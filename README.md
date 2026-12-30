# skills

My [Agent Skills](https://agentskills.io).

[日本語README](README_ja.md)

## Installation

- For Claude Code and Codex, register `mjun0812/skills` as a marketplace and install the `mjun-skills` plugin to get all its skills together.
- To select individual skills, use `npx skills` or `gh skill`. The behavior of `apm` depends on the target agent.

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
codex plugin add mjun-skills@mjun
codex plugin marketplace upgrade mjun
codex plugin remove mjun-skills@mjun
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

Requires apm 0.38 or later.

```bash
# Install the whole repo (registered as a plugin in Claude Code)
apm install mjun0812/skills

# Install specific skills (in Claude Code, project scope only)
apm install mjun0812/skills --skill git-commit

# Install a single skill by subpath (also works with -g)
apm install mjun0812/skills/skills/git/git-commit

# Specify target harnesses
apm install mjun0812/skills -t claude,codex

# Pin to a git tag
apm install mjun0812/skills#v1.0.0

# Update
apm update
```

## Skills

Skills marked × in the `auto-invoke` column run only when the user names them.

### [git](skills/git) / [github](skills/github)

| skill                                                                | auto-invoke | Description                                                                                            |
| -------------------------------------------------------------------- | :---------: | ------------------------------------------------------------------------------------------------------ |
| [git-commit](skills/git/git-commit)                                  |      ○      | Review the current changes and commit them in Conventional Commits format                              |
| [git-fix-conflict](skills/git/git-fix-conflict)                      |      ○      | Detect and resolve conflicts from merge, rebase, cherry-pick, and more                                 |
| [github-fix-ci](skills/github/github-fix-ci)                         |      ○      | Analyze CI failures and fix them automatically                                                         |
| [github-issue-create](skills/github/github-issue-create)             |      ○      | Verify the claims in the draft and search related issues, then create one GitHub Issue                 |
| [github-issue-resolve](skills/github/github-issue-resolve)           |      ○      | Run investigation → worktree creation → implementation → PR creation end-to-end from an issue          |
| [github-issue-update](skills/github/github-issue-update)             |      ×      | Review open issues across the board and apply close / follow-up / label changes in bulk after approval |
| [github-pr-create](skills/github/github-pr-create)                   |      ○      | Create a Pull Request from the current branch                                                          |
| [github-pr-fix](skills/github/github-pr-fix)                         |      ○      | Detect all PR problems (conflicts, CI failures, review comments) and fix them in a git worktree        |
| [github-pr-review](skills/github/github-pr-review)                   |      ○      | Review a PR with Finder/Verifier subagents and post a report and inline comments                       |
| [github-resolve-pr-comment](skills/github/github-resolve-pr-comment) |      ○      | Check PR review comments, address them, and reply                                                      |
| [work-report](skills/github/work-report)                             |      ×      | Report the PR, issue, review, and coding agent work done in a period as one HTML page                  |

`github-pr-create` is inspired by the [`pr` skill in mattpocock/skills](https://github.com/mattpocock/skills/tree/main/skills/engineering/pr).

### [delegation](skills/delegation)

| skill                                                      | auto-invoke | Description                                                                     |
| ---------------------------------------------------------- | :---------: | ------------------------------------------------------------------------------- |
| [resume-other-agent](skills/delegation/resume-other-agent) |      ×      | Restore another coding agent's previous work from its session log and resume it |

### [planning](skills/planning)

| skill                                              | auto-invoke | Description                                                                                                     |
| -------------------------------------------------- | :---------: | --------------------------------------------------------------------------------------------------------------- |
| [experiment-plan](skills/planning/experiment-plan) |      ×      | Refine a machine learning experiment plan through dialogue and save it                                          |
| [grill-me](skills/planning/grill-me)               |      ○      | Keep questioning the user until every decision point in a plan or design is resolved                            |
| [grill-self](skills/planning/grill-self)           |      ○      | Resolve every decision point through the agent's own research and self-questioning, then present a decision log |

### [research](skills/research)

| skill                                          | auto-invoke | Description                                                                        |
| ---------------------------------------------- | :---------: | ---------------------------------------------------------------------------------- |
| [mjun-research](skills/research/mjun-research) |      ○      | Verify claims against public sources in English and Japanese and cite the evidence |
| [wiki-eval](skills/research/wiki-eval)         |      ○      | Evaluate answers against a knowledge base and report evidence for each verdict     |

### [review](skills/review)

| skill                                            | auto-invoke | Description                                                                                                                                   |
| ------------------------------------------------ | :---------: | --------------------------------------------------------------------------------------------------------------------------------------------- |
| [self-review](skills/review/self-review)         |      ×      | Adversarially review your own branch changes or one commit and report only verified findings without posting to GitHub                        |
| [snapshot-review](skills/review/snapshot-review) |      ○      | Adversarially review a snapshot prepared by a calling skill and return only verified findings. Called by `github-pr-review` and `self-review` |

### [mjun](skills/mjun)

A development flow that connects routing a request, writing a brief, implementing it, and verifying it. Working documents live under `.mjun/` in the target repository. The skills read each other's files by relative path, so install all seven together.

| skill                                            | auto-invoke | Description                                                                                                                                     |
| ------------------------------------------------ | :---------: | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| [mjun-start](skills/mjun/mjun-start)             |      ○      | Route a development request to a small change, bug fix, refactoring, performance improvement, or new feature, and run a flow of matching weight |
| [mjun-grilling](skills/mjun/mjun-grilling)       |      ○      | Resolve the open decisions in a plan or design by asking the user                                                                               |
| [mjun-implement](skills/mjun/mjun-implement)     |      ○      | Carry a brief or design doc from implementation through commit and PR creation                                                                  |
| [mjun-orchestrate](skills/mjun/mjun-orchestrate) |      ×      | Drive several worker agents in Herdr or Rex panes, sending requests and answering on the user's behalf                                          |
| [mjun-review-loop](skills/mjun/mjun-review-loop) |      ○      | Repeat another agent's review and the fixes until no findings remain                                                                            |
| [mjun-principles](skills/mjun/mjun-principles)   |      ×      | Hold the principles for writing code and running work that the mjun-* skills share, with their index; read by the other mjun-* skills           |
| [mjun-rule-lint](skills/mjun/mjun-rule-lint)     |      ○      | Turn written code conventions into local lints that stay out of the repository                                                                  |

The `principles/` of `mjun-implement` are based on the principles of pstack in [cursor/plugins](https://github.com/cursor/plugins) (MIT License).

### [prompts](skills/prompts)

| skill                                               | auto-invoke | Description                                                                                             |
| --------------------------------------------------- | :---------: | ------------------------------------------------------------------------------------------------------- |
| [harness-audit](skills/prompts/harness-audit)       |      ×      | Call `harness-audit` from `claude-api` to audit harness code written for older models                   |
| [prompt-audit](skills/prompts/prompt-audit)         |      ×      | Call `prompt-audit` from `claude-api` to audit prompt text that no longer fits the model or the project |
| [prune-agent-text](skills/prompts/prune-agent-text) |      ×      | Audit agent-facing text and prune it by replacing it with code, types, lints, and tests                 |
| [prune-test](skills/prompts/prune-test)             |      ×      | Examine every test in the codebase and list the ones that can be deleted or merged                      |

`harness-audit` and `prompt-audit` are aliases that call the `claude-api` skill from [anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/claude-api). Where `claude-api` is missing, they fetch the procedure from the same repository and run it.

The `prune-agent-text` skill is based on [poteto's post](https://x.com/poteto/status/2128595523787431957).

The `prune-test` skill is based on [catnose's post](https://x.com/catnose99/status/2098238001403113924).

### [agent-skill](skills/agent-skill)

| skill                                               | auto-invoke | Description                                                                                    |
| --------------------------------------------------- | :---------: | ---------------------------------------------------------------------------------------------- |
| [writing-skills](skills/agent-skill/writing-skills) |      ○      | Create, edit, or review a skill: run subagents without and with it to check that agents comply |

### [writing](skills/writing)

| skill                                                               | auto-invoke | Description                                                                |
| ------------------------------------------------------------------- | :---------: | -------------------------------------------------------------------------- |
| [cognitive-rhythm-writing](skills/writing/cognitive-rhythm-writing) |      ○      | Guidelines for designing rhythm and tempo in expository writing            |
| [japanese-tech-writing](skills/writing/japanese-tech-writing)       |      ○      | Writing guidelines for Japanese technical documents and book manuscripts   |
| [japanese-writing](skills/writing/japanese-writing)                 |      ○      | Write or revise Japanese prose under rules chosen for the kind of document |
| [stop-ai-slop-jp](skills/writing/stop-ai-slop-jp)                   |      ○      | Rewrite AI-generated Japanese into natural, readable prose                 |

The `cognitive-rhythm-writing` skill is adapted from [k16shikano's original gist](https://gist.github.com/k16shikano/eb2929f13ed19c97188393d297be8432).

The `japanese-tech-writing` skill is adapted from [k16shikano's original gist](https://gist.github.com/k16shikano/fd287c3133457c4fd8f5601d34aa817d). The original is released under the Unlicense.

The `japanese-writing` skill merges the rules of `japanese-tech-writing` and `stop-ai-slop-jp`, and draws on [nanaism/yomiyasu](https://github.com/nanaism/yomiyasu).

### [design](skills/design)

| skill                                          | auto-invoke | Description                                                                                            |
| ---------------------------------------------- | :---------: | ------------------------------------------------------------------------------------------------------ |
| [mjun-ui-design](skills/design/mjun-ui-design) |      ×      | Hold mjun's design rules and preferences for UIs and web pages, with an index of when each one applies |

The design rules of `mjun-ui-design` are inspired by [shadcn/ui](https://ui.shadcn.com).

### [docs](skills/docs)

| skill                            | auto-invoke | Description                                                                                                       |
| -------------------------------- | :---------: | ----------------------------------------------------------------------------------------------------------------- |
| [doc-sync](skills/docs/doc-sync) |      ×      | Detect and fix drift between documentation and the implementation                                                 |
| [exhtml](skills/docs/exhtml)     |      ○      | Explain a concept or system as a single self-contained HTML page with a glossary, figures, and a dark/light theme |
| [flowhtml](skills/docs/flowhtml) |      ○      | Reproduce an app's screens and visualize transitions on a Figma/Miro-style infinite canvas in a single HTML file  |

### [tools](skills/tools)

| skill                                             | auto-invoke | Description                                                                                           |
| ------------------------------------------------- | :---------: | ----------------------------------------------------------------------------------------------------- |
| [duckdb](skills/tools/duckdb)                     |      ○      | Check the schema of record-based data files with the DuckDB CLI before aggregating or converting them |
| [ghostty-control](skills/tools/ghostty-control)   |      ○      | Control Ghostty windows, tabs, and terminals on macOS via AppleScript                                 |
| [terminal-browser](skills/tools/terminal-browser) |      ○      | Show pages to the user in a terminal pane with terminal-browser and drive the open tab                |
| [x-read](skills/tools/x-read)                     |      ○      | Read X posts from their URL for free, and use the X API only for search and bookmarks                 |

### Skill's Dependencies

```mermaid
flowchart LR
    github-issue-resolve --> git-commit & github-pr-create
    github-pr-create --> git-commit
    github-pr-fix --> git-fix-conflict & github-fix-ci & github-resolve-pr-comment
    github-pr-review & self-review --> snapshot-review
    mjun-start --> mjun-implement & mjun-review-loop & git-commit & github-pr-create
    mjun-implement --> mjun-start & mjun-review-loop & mjun-rule-lint & git-commit & github-pr-create & github-resolve-pr-comment
    mjun-review-loop --> self-review & git-commit
    mjun-implement -.-> agent-browser
    mjun-orchestrate -.-> herdr & rex
    cognitive-rhythm-writing --> japanese-tech-writing
    exhtml -.-> japanese-writing & japanese-tech-writing & cognitive-rhythm-writing & stop-ai-slop-jp
```

Solid lines are required calls; dotted lines are optional calls, loaded when installed. `mjun-orchestrate` loads `herdr` or `rex`, whichever multiplexer it runs in. `herdr`, `rex`, and `agent-browser` are skills distributed outside this repository.

External tools each skill depends on are listed below. Without an optional tool, only the part that uses it is skipped. See each skill's README for details.

| Skill                       | Required                                               | Optional                         |
| --------------------------- | ------------------------------------------------------ | -------------------------------- |
| `git-commit`                | `git`                                                  | -                                |
| `git-fix-conflict`          | `git`, `gh`                                            | -                                |
| `github-fix-ci`             | `git`, `gh`                                            | -                                |
| `github-issue-create`       | `gh`                                                   | -                                |
| `github-issue-resolve`      | `git`, `gh`                                            | -                                |
| `github-issue-update`       | `gh`                                                   | -                                |
| `github-pr-create`          | `git`, `gh`                                            | -                                |
| `github-pr-fix`             | `git`, `gh`, `jq`                                      | -                                |
| `github-pr-review`          | `git`, `gh`, `jq`, `python3`                           | -                                |
| `github-resolve-pr-comment` | `git`, `gh`, `jq`                                      | -                                |
| `work-report`               | `git`, `gh`, `jq`, `python3` (3.11+)                   | -                                |
| `resume-other-agent`        | `git`, `rg`, `jq`                                      | `sqlite3`, `lsof`, `zstd`        |
| `experiment-plan`           | -                                                      | `oxfmt`                          |
| `self-review`               | `git`, `gh`, `jq`                                      | `hunk`, `herdr`                  |
| `snapshot-review`           | `git`                                                  | -                                |
| `mjun-start`                | `git`, `gh`, `zsh`                                     | -                                |
| `mjun-implement`            | `git`, `gh`, `zsh`, `shasum`                           | `gitleaks`, `curl`, `tmux`       |
| `mjun-orchestrate`          | `herdr` or `rex`, `git`, `jq`, `zsh`                   | -                                |
| `mjun-review-loop`          | `git`, `gh`, `zsh`                                     | `herdr` or `rex`, `jq`           |
| `mjun-principles`           | -                                                      | -                                |
| `mjun-rule-lint`            | `ast-grep`, `git`, `zsh`                               | -                                |
| `writing-skills`            | -                                                      | `claude` CLI, `codex` CLI, `git` |
| `mjun-ui-design`            | -                                                      | -                                |
| `exhtml`                    | `python3`                                              | -                                |
| `flowhtml`                  | `python3`                                              | -                                |
| `duckdb`                    | `duckdb` CLI (1.5+)                                    | -                                |
| `ghostty-control`           | macOS, Ghostty (1.4+)                                  | -                                |
| `terminal-browser`          | `terminal-browser` CLI, a terminal with kitty graphics | -                                |
| `x-read`                    | `curl`, `jq`                                           | `xurl` (search and bookmarks)    |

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
