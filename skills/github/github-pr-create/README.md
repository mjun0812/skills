# github-pr-create

[日本語](README_ja.md)

Push the current branch and open a Pull Request. The title and body are generated from the commits and diff against the base branch. Labels are chosen from the repository's existing ones, and the PR is always assigned to `@me`.

To file an issue instead, use [`github-issue-create`](../github-issue-create/README.md). To implement an issue and open the PR in one run, use [`github-issue-resolve`](../github-issue-resolve/README.md), which calls this skill at the end.

## Usage

- "PR作って"
- "pull request作成して"

```text
/github-pr-create
/github-pr-create --draft
/github-pr-create --dry-run
/github-pr-create language=ja
```

## Arguments

| Argument    | Effect                                                                                                                                    |
| ----------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| `language`  | Language of the PR title and body (`ja`, `en`). Defaults to the language of the repository's PR template, then the conversation language. |
| `spec`      | Number of the issue the PR resolves. Passed by calling skills.                                                                            |
| `--draft`   | Open the PR as a draft.                                                                                                                   |
| `--dry-run` | Show the title, body, base, and head. Does not push or create the PR.                                                                     |

## Behavior

- When the current branch already has a PR, it shows the URL and state and stops without committing or pushing.
- Uncommitted changes are committed through `git-commit` in the PR language. On the default branch, it creates a new branch. Neither step waits for the user's approval.
- The base branch is the one named in the conversation, otherwise the default branch. When the branch is stacked on another open PR, it uses that PR's head branch. The reason for the choice is reported.
- Asks the user before a push that rewrites history.
- Fills in the repository's PR template, keeping its headings and order. Without one, it uses only the sections that apply out of Overview, Related Issues, Usage, Breaking Changes, and Validation. When only Overview and Related Issues apply, the Overview heading is omitted.
- Shows added, deleted, moved, or renamed files as a tree-shaped `diff`, and changes to state transitions or to flows that span several functions as a diagram.
- Checks callers outside the diff when existing behavior changes.
- Leaves out the results of commands that CI runs and changes that are evident from the code.
- Keeps private repository information out of PRs on public repositories.

The bundled templates cover [English](references/pr_template.md) and [Japanese](references/pr_template_ja.md). See the [visual guidelines](references/visuals.md) for diagrams and attachments.

## Dependencies

- [`git-commit`](../../git/git-commit/README.md) for commits
- `git` and `gh` CLI
