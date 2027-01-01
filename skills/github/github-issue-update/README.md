# github-issue-update

[日本語](README_ja.md)

Scan all open issues and propose three kinds of updates: closing (resolved, duplicate, stale), adding comments (extra information, or a body that no longer matches the code), and adding or removing labels. A summary is shown first and nothing is written until the user approves it.

Only open issues are inspected; closed issues and PRs are not.

The skill has `disable-model-invocation: true`. It runs only when the user names it; the running agent never picks it from the request on its own.

## Usage

```text
/github-issue-update
/github-issue-update language=en --max 20
```

In Codex, name it with `$github-issue-update`.

## Arguments

| Argument    | Effect                                                |
| ----------- | ----------------------------------------------------- |
| `language`  | Language of the comments posted. Defaults to `ja`.    |
| `--max <N>` | Cap on candidates applied per run. Defaults to `100`. |

## Behavior

- Close candidates: duplicates among open issues (the older one is kept), resolved issues, and stale issues (not updated for over 90 days and with no comments or only vague completion criteria). An issue being closed gets a reason comment and no other change.
- Label candidates use only labels that already exist in the repository.
- Comment candidates are cross-links to related open issues and mismatches between the body and the current code.
- When candidates exceed `--max`, they are picked in this order: resolved close, duplicate close, stale close, label changes, comments. The number left out is reported.
- Candidates are listed in the conversation with their reasons, grouped into close, label changes, and comments. Reply with what to apply, such as "apply all" or "leave out #5".
- The final report lists closed, relabeled, commented, skipped, capped, and failed counts.

## Dependencies

- `gh` CLI (stops if not authenticated)

The full procedure lives in [SKILL.md](SKILL.md).
