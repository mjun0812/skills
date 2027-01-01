# github-pr-fix

[日本語](README_ja.md)

Bring a PR back to a mergeable state. It detects merge conflicts, failing CI, and unresolved review comments, and runs only the sub-skills that match what it found. All work happens in a dedicated worktree created from the PR head, and the fixes are pushed to the PR head branch.

To fix only conflicts or only CI, use [`git-fix-conflict`](../../git/git-fix-conflict/README.md) or [`github-fix-ci`](../github-fix-ci/README.md) directly. Requests to handle review comments come to this skill. To handle only review comments in the worktree you are already working in, name [`github-resolve-pr-comment`](../github-resolve-pr-comment/README.md) explicitly.

## Usage

- "レビューコメント来てるよ"
- "レビューコメントに対応して"
- "PRの問題を全部直して"
- "PRをまとめて修正して"

```text
/github-pr-fix
/github-pr-fix 123
```

## Arguments

| Argument    | Effect                                          |
| ----------- | ----------------------------------------------- |
| `PR number` | PR to fix. Defaults to the current branch's PR. |

## Behavior

- Stops with an error when no PR is found, or when the PR comes from a fork the user cannot push to.
- Checks out the latest PR head, detached, in a dedicated worktree. No local branch is created. If another worktree still holds uncommitted fixes for the head branch, it leaves them untouched, stops, and asks what to do.
- The language of the PR's title and body is passed to every sub-skill.
- Handles only what it finds among conflicts, failing CI, and unaddressed comments (unresolved threads, review bodies, PR comments). Checks still running are not waited for and are noted in the final report.
- Sub-skills run in this order, and a failure in one does not stop the next: `git-fix-conflict`, `github-fix-ci`, `github-resolve-pr-comment`. Pushing and replying happen without asking for confirmation.
- Pushes go explicitly to the PR head branch with `git push <remote> HEAD:<head branch>`. For PRs from forks, the head repository is the push target.
- When fixes were pushed, the PR description is updated only where a fix made a statement untrue or added a behavior change the description lacks. Headings and all other text are kept, and the history of the fix is not written. Fixes that do not affect the description leave it unchanged. When someone else authored the PR, the description is not edited, and the proposed update is shown in the summary instead.
- The original working tree is never edited. At the end, it shows a summary with the number of items handled, followed by the full report returned by each sub-skill that was called.
- This run's worktree is removed when there are no uncommitted changes or unpushed commits. Otherwise it is kept, and the path and reason are reported.

- [Fetch unresolved threads](scripts/fetch_review_threads.sh) and check review bodies and PR comments for outstanding requests. Report templates are available in [English](references/summary_template.md) and [Japanese](references/summary_template_ja.md).

## Dependencies

- Skills: [`git-fix-conflict`](../../git/git-fix-conflict/README.md), [`github-fix-ci`](../github-fix-ci/README.md), [`github-resolve-pr-comment`](../github-resolve-pr-comment/README.md)
- `git`, `gh`, `bash` and `jq`

The full procedure lives in [SKILL.md](SKILL.md).
