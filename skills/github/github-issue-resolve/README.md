# github-issue-resolve

[日本語](README_ja.md)

Take a GitHub issue number through investigation, implementation in a dedicated worktree, and PR creation in one run. Only changes that pass review and the repository's own verification commands are finalized, and the original working tree is not modified.

The output is a PR that references the issue (`Closes #N`). To only open a PR from the current branch, use [`github-pr-create`](../github-pr-create/README.md).

## Usage

- 「#Nを解決して」
- 「issueから実装してPRまで」

```text
/github-issue-resolve 123
/github-issue-resolve #123 --draft
/github-issue-resolve 123 --dry-run
```

## Arguments

| Argument    | Effect                                                                      |
| ----------- | --------------------------------------------------------------------------- |
| `issue`     | Issue number (required). `#` prefix optional.                               |
| `--draft`   | Open the PR as a draft.                                                     |
| `--dry-run` | Stop after the investigation and proposed approach. No worktree is created. |

## Behavior

- Derives the acceptance criteria from the issue's body, comments, and labels. It stops and reports when the issue is closed, or when it conflicts with the repository's rules or the current code.
- If information needed to decide the approach is missing, it stops and asks specific questions with options or a recommendation, instead of guessing.
- Shows the approach briefly without asking for confirmation.
- Creates a worktree on a `<type>/<issue-number>-<slug>` branch from the latest default branch.
- Implements the change in the main conversation. If the repository has a test suite, it writes a failing test before changing behavior.
- Runs every verification command found in CI and the manifests. It stops if two fixes do not clear a failure caused by this change. Commands that already failed before the change are left alone, noted in the PR and the final report, and do not stop the run.
- A fresh reviewer subagent ([templates/reviewer-prompt.md](templates/reviewer-prompt.md)) reviews the whole change once. The main conversation fixes the findings and reruns the commands, then the same reviewer checks the fixes. Changes are sent back at most twice, then the run stops and reports the unresolved findings.
- Commits and opens the PR through `git-commit` and `github-pr-create`, then verifies that the PR body contains `Closes #N`.
- Reports the issue, branch, PR URL, and size of the change. Once the PR exists and there are no uncommitted changes or unpushed commits, this run's worktree and local branch are removed. Otherwise both are kept, and the path and reason are reported.

## Dependencies

- Skills: [`git-commit`](../../git/git-commit/README.md), [`github-pr-create`](../github-pr-create/README.md)
- `gh` and `git` CLIs

The full procedure lives in [SKILL.md](SKILL.md).
