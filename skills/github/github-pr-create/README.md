# github-pr-create

[日本語](README_ja.md)

Push the current branch and open a Pull Request. The title and body are generated from the commits and diff against the base branch. For small PRs, one to three sentences cover the purpose and context. Labels are chosen from the repository's existing ones, and the PR is always assigned to `@me`.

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
- With the bundled template, includes Related Issues after the opening paragraph whenever there are issue links, even for small PRs. Omits the Overview heading when the purpose and context fit in one to three sentences and no other sections apply.
- Background explains why the change is needed. Design Decisions covers reasons for passing over a simpler approach or an existing convention, or limitations and trade-offs the change accepts. It appears only when one of these applies.
- When existing behavior changes, the skill checks callers outside the diff and adds headings such as Migration Steps or Limitations when users need to act or face a restriction.
- Includes evidence beyond CI that helps reviewers assess the change, such as reproduction results, measurements, or visual changes. Uses `diff` blocks for small code changes and file tree changes. Diagrams and validation images follow `references/visuals.md`.
- Avoids speculation and keeps private repository information out of public PRs.
- Pushes with a normal push; `--force-with-lease` is used only after confirming with the user.
- The body is passed to `gh pr create` with `--body-file`. The result shows the PR URL, title, base and head, related issues, labels, and change size.

## Details by PR purpose

Small PRs skip playbooks. When readers need more context, the skill selects one playbook based on the primary goal. Changes outside these categories, such as documentation or CI updates, use the shared rules alone. Every PR identifies any breaking changes and required actions.

| Primary goal                            | Details to include                                               |
| --------------------------------------- | ---------------------------------------------------------------- |
| [Feature](playbooks/feature.md)         | Usage and expected results                                       |
| [Bug fix](playbooks/bugfix.md)          | Trigger, cause, and reproduction results                         |
| [Refactoring](playbooks/refactor.md)    | Behavior to preserve and changes to structure or execution flow  |
| [Performance](playbooks/performance.md) | Bottleneck, measurement conditions, and before-and-after results |

## Dependencies

- [`git-commit`](../../git/git-commit/README.md) for commits
- `git` and `gh` CLI

The full procedure lives in [SKILL.md](SKILL.md).
