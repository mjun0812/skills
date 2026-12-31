# github-fix-ci

[日本語](README_ja.md)

Find the cause of failing CI on a PR (or the current branch), fix it, and commit and push.

To fix conflicts, CI, and review comments together, use [`github-pr-fix`](../github-pr-fix/README.md), which calls this skill.

## Usage

- "CIを直して"
- "CIが落ちているので修正して"

```text
/github-fix-ci
/github-fix-ci 123 --dry-run
/github-fix-ci --no-commit
```

## Arguments

| Argument      | Effect                                                           |
| ------------- | ---------------------------------------------------------------- |
| `PR number`   | PR to check. Defaults to the current branch's PR.                |
| `--no-commit` | Fix the files but skip commit and push.                          |
| `--dry-run`   | Report the cause and the proposed fix without changing anything. |

## Behavior

- With a PR, it commits and pushes the fix without asking. Without one, it leaves the commit and push to the user.
- The commit message follows the PR's language (English when ambiguous): `fix: resolve CI failures - <description>` or `fix: CI失敗を修正 - <説明>`.
- It does not wait for CI to finish.
- Suspected flaky tests are reported without changing code. When it cannot decide on a fix, it asks the user before changing anything.

## Dependencies

- `git` and `gh` CLI

The full procedure lives in [SKILL.md](SKILL.md).
