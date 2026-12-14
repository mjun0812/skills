# github-pr-create

[日本語](README_ja.md)

Push the current branch and open a Pull Request. The title and body are generated from the commits and diff against the base branch. The [bundled template](references/pr_template.md) explains what changes and why in one to three sentences, including any rationale reviewers need. Labels are chosen from the repository's existing ones, and the PR is always assigned to `@me`.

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
| `spec`      | Issue number to treat as the primary `Closes` candidate. Passed by calling skills.                                                        |
| `--draft`   | Open the PR as a draft.                                                                                                                   |
| `--dry-run` | Show the generated title, body, base/head, and any diagram or image artifacts. No push, no attachment upload, no `gh pr create`.          |

## Behavior

- On the default branch, it creates a branch named after the changes. With uncommitted changes, it hands the commit to `git-commit` along with the PR language, and `git-commit` decides how to split the commits. Neither step waits for the user's approval.
- The base branch is the one the user named in conversation, otherwise the default branch. If unrelated commits would be included, it picks the open PR head branch that HEAD is stacked on, or asks. The chosen base, the reason, and the commit list are reported so a wrong guess is visible.
- Stops and shows the URL and state when a PR already exists for the current branch.
- Keeps the repository's PR template headings and order even for small PRs and marks empty sections as `N/A`.
- With the bundled template, always includes Related Issues when there are issue links. Omits the Overview heading when no other sections apply.
- Shows added, deleted, moved, or renamed files in a tree-shaped `diff` immediately after the overview. Skips the tree when the only addition to the layout is a supporting decision record. Avoids listing changes evident from the code.
- Checks callers outside the diff when existing behavior changes. Gives one Usage example when a new action or setting needs explanation. Groups the impact and migration instructions under Breaking Changes.
- Reserves Validation for evidence beyond CI that helps reviewers, such as reproduction results, performance tables, or side-by-side screenshots. Diagrams and images follow the [visual guidelines](references/visuals.md).
- Avoids speculation and keeps private repository information out of public PRs.
- Pushes with a normal push; `--force-with-lease` is used only after confirming with the user.
- The body is passed to `gh pr create` with `--body-file`. The result shows the PR URL, title, base and head, related issues, labels, and change size.

## Dependencies

- [`git-commit`](../../git/git-commit/README.md) for commits
- `git` and `gh` CLI

The full procedure lives in [SKILL.md](SKILL.md).
