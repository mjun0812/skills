# github-resolve-pr-comment

[日本語](README_ja.md)

Collect the review comments on a PR, verify their validity against the code and specs, and apply any needed fixes and replies. It covers all three kinds of comments: inline review threads, review bodies, and PR comments. Fixes are committed and pushed, and every unresolved thread gets a reply. Those replies are the only thing posted to GitHub; the outcome for every comment is shown in the chat.

Plain requests such as "レビューコメント来てるよ" or "レビューコメントに対応して" go to [`github-pr-fix`](../github-pr-fix/README.md), which calls this skill. Use this skill when you name it explicitly, or when you want only the review comments handled in the current working tree.

## Usage

- "github-resolve-pr-commentでレビューコメントに対応して"
- "このworktreeでレビューコメントだけに対応して"

```text
/github-resolve-pr-comment
/github-resolve-pr-comment 123 --dry-run
```

## Arguments

| Argument    | Effect                                                                                                                  |
| ----------- | ----------------------------------------------------------------------------------------------------------------------- |
| `PR number` | PR to handle. Defaults to the current branch's PR. If the current branch has no PR, the skill stops without any change. |
| `--dry-run` | Show the verification results and planned response. No edits, commit, push, or replies.                                 |

## Behavior

- Valid findings are fixed, committed, and pushed without asking first. Comments that are factually wrong or otherwise not worth acting on are left unchanged and answered with the rationale.
- It asks the user before editing when a comment calls for a large design change or its intent is unclear.
- Every unresolved thread gets a reply, including informational ones and findings the reviewer has withdrawn. Resolved threads are skipped.
- Review bodies and PR comments get no reply on GitHub. The answers are written in the chat.
- Commit messages and replies use the language of the PR's title and body, or English when ambiguous.
- If `jafix` is available, the skill checks Japanese replies before posting.

- [Fetch unresolved threads](scripts/fetch_review_threads.sh) and [reply to each thread](scripts/post_review_reply.sh). Report templates are available in [English](references/comment_summary_template.md) and [Japanese](references/comment_summary_template_ja.md).

## Dependencies

- `git`, `gh`, `bash` and `jq`

The full procedure lives in [SKILL.md](SKILL.md).
