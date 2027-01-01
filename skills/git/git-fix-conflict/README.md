# git-fix-conflict

[日本語](README_ja.md)

Resolves conflicts from an in-progress merge, rebase, cherry-pick, revert, `am`, or `apply`, and completes the operation. When no operation is in progress, it resolves conflicts with the base and pushes to the specified PR or, by default, the current branch's PR.

## Usage

- "コンフリクトを直して"
- "マージコンフリクトを解消して"

```text
/git-fix-conflict
/git-fix-conflict --dry-run
```

## Arguments

| Argument    | Effect                                                                                   |
| ----------- | ---------------------------------------------------------------------------------------- |
| `PR number` | When no operation is in progress, use this PR. Defaults to the current branch’s PR.      |
| `--dry-run` | Show only the conflicting files and the proposed resolutions, without changing anything. |

## Behavior

- When the designs on the two sides are incompatible, it shows the differences and asks the user to decide.
- The first line of a merge commit is `merge: resolve conflicts with <branch>` (in Japanese, `merge: <branch>とのコンフリクトを解消`). The language follows the PR, or the recent commits when there is no PR.
- It asks before any push that rewrites history, and uses `--force-with-lease`.
- It reports a table of the resolved files, resolutions, and reasons, plus the operations it ran, in the language of the request.

The report follows the [English](references/summary_template.md) or [Japanese](references/summary_template_ja.md) template.

## Dependencies

- `git` and `gh` CLIs

The full procedure lives in [SKILL.md](SKILL.md).
