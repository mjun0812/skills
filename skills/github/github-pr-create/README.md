# github-pr-create

[日本語](README_ja.md)

Push the current branch and open a Pull Request. The title and body are generated from the commits and diff against the base branch. The body always has an overview and validation; changes, scope, design decisions, and blast radius appear only when there is something to say. Labels are chosen from the repository's existing ones, and the PR is always assigned to `@me`.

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
- Uses the repository's PR template when present (headings and order kept as is), marking sections with nothing to say as `N/A`. Otherwise uses `references/pr_template.md` or `pr_template_ja.md`, omitting optional sections with nothing to say.
- Each fact is written under one heading only. Changes state what behaves differently, and design decisions give the reason wherever the PR passes over a simpler approach or an existing convention, or accepts a limitation.
- When the PR changes the behavior of something that already exists, it searches for the code outside the diff that uses it. Those locations go in the blast radius table. Related work deliberately left out of the PR goes under scope.
- The body is written from the commit list and diff, not from memory. It does not invent facts and does not mention private repositories when posting to a public one.
- Validation and multiple design decisions go in tables, and logs in `<details>`. The validation table holds the results of exercising the behavior the PR changes, with at most one row for each line of the changes and each row of the blast radius, and leaves out the commands CI runs. A breaking change goes on a line of the changes starting with "Breaking change:".
- Where text alone is unclear, it follows `references/visuals.md` and adds a `diff` or tree block, Mermaid, or an image.
- Pushes with a normal push; `--force-with-lease` is used only after confirming with the user.
- The body is passed to `gh pr create` with `--body-file`. The result shows the PR URL, title, base and head, related issues, labels, and change size.

## Dependencies

- [`git-commit`](../../git/git-commit/README.md) for commits
- `git` and `gh` CLI

The full procedure lives in [SKILL.md](SKILL.md).
