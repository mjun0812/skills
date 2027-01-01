# git-fix-conflict

[日本語](README_ja.md)

Resolves conflicts from an in-progress merge, rebase, cherry-pick, revert, `am`, or `apply`, and completes the operation. When no operation is in progress, it resolves conflicts with the base and pushes to the specified PR or, by default, the current branch's PR.

## Usage

- "コンフリクトを直して"
- "マージコンフリクトを解消して"

```text
/git-fix-conflict
/git-fix-conflict 123
/git-fix-conflict --dry-run
```

## Arguments

| Argument    | Effect                                                                                   |
| ----------- | ---------------------------------------------------------------------------------------- |
| `PR number` | When no operation is in progress, use this PR. Defaults to the current branch’s PR.      |
| `--dry-run` | Show only the conflicting files and the proposed resolutions, without changing anything. |

## Behavior

- Checks for an in-progress operation, unresolved files, and the PR's state, and exits with a report when no conflicts exist.
- With unresolved files, it completes the in-progress operation without starting a new merge or rebase. Otherwise, it resolves conflicts with `git merge origin/<base-branch>` (never starting a new rebase). With `--dry-run`, it detects conflicts non-destructively with `git merge-tree`.
- Resolves each conflict accounting for how `HEAD (ours)` and `theirs` swap meaning across operations; when the designs on the two sides are incompatible, it shows the differences and asks the user to decide.
- The first line of a merge commit is `merge: resolve conflicts with <branch>` (in Japanese, `merge: <branch>とのコンフリクトを解消`). The language follows the PR, or the recent commits when there is no PR.
- Runs the repository's test, lint, and build checks after resolving, and revisits the affected resolution if any check fails.
- Pushes only when the PR branch needs the update. It asks before any push that rewrites history, and uses `--force-with-lease`.
- Reports a table of the resolved files, resolutions, and reasons, plus the operations it ran, in the language of the request, following the [English](references/summary_template.md) or [Japanese](references/summary_template_ja.md) template.

## Dependencies

- `git` and `gh` CLIs

The full procedure lives in [SKILL.md](SKILL.md).
