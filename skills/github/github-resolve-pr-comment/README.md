# github-resolve-pr-comment

[日本語](README_ja.md)

Collect the review comments on a PR, verify their validity against the code and specs, decide how to handle each, and apply any needed fixes and replies. It covers all three kinds of comments: inline review threads, review summary bodies, and PR-level issue comments. Every comment is verified on equal footing regardless of how the reviewer framed it, organized into Fixed, Declined / Discussion, Questions, or Informational; needed fixes are committed and pushed, and every unresolved inline thread gets a reply. Those replies are the only thing posted to GitHub; the outcome for every comment is shown in the chat as a response summary.

Plain requests such as "レビューコメント来てるよ" or "レビューコメントに対応して" go to [`github-pr-fix`](../github-pr-fix/README.md), which calls this skill. Use this skill when you name it explicitly, or when you want only the review comments handled in the current working tree.

## Usage

- "github-resolve-pr-commentでレビューコメントに対応して"
- "このworktreeでレビューコメントだけに対応して"

```text
/github-resolve-pr-comment
/github-resolve-pr-comment 123 --dry-run
```

## Arguments

| Argument    | Effect                                                                                  |
| ----------- | --------------------------------------------------------------------------------------- |
| `PR number` | PR to handle. Defaults to the current branch's PR.                                      |
| `--dry-run` | Show the verification results and planned response. No edits, commit, push, or replies. |

## Behavior

- Unresolved threads (`isResolved=false`) are the unit of work, regardless of review state or `isOutdated`. Resolved threads are skipped.
- Duplicate topics are merged with the inline thread preferred; comments the same reviewer explicitly retracted are dropped.
- Every comment is treated equally regardless of reviewer framing (severity labels, tone, review state) or author (human or bot), and its premises and claims are verified against the code, callers, tests, specs, and git history before deciding. Valid, in-scope findings are fixed; comments that are factually wrong, already handled, conflict with the spec, over-engineered, out of scope, or carry more risk than benefit are left unchanged and answered with the verified rationale. Questions are answered after checking the facts, and information is acknowledged.
- Code changes are committed and pushed with a message in the PR's language (detected from its title and body, English when ambiguous). With no code change, commit and push are skipped.
- Replies to inline threads go to the thread's root comment through `scripts/post_review_reply.sh`. Bodies are always passed as files. If `jafix` is available, the skill checks substantive Japanese replies before posting.
- Review summary bodies and PR-level issue comments get no reply on GitHub. Their outcome is recorded in the response summary.
- The response summary follows `references/comment_summary_template.md` or `_ja` and is shown in the chat as the final output. It is not posted to GitHub.
- It asks the user before acting when a comment's intent is unclear or a large design change is needed.

## Dependencies

- `git`, `gh`, and `jq` CLIs

The full procedure lives in [SKILL.md](SKILL.md).
