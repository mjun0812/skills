# github-pr-review

[日本語](README_ja.md)

Adversarially review a GitHub Pull Request and post only verified findings as a review report plus inline comments. The review is shown for confirmation before posting; with `--auto` it is posted without asking. Working from a snapshot worktree of the PR head, two Finder subagents with different focuses propose findings and a Claim subagent checks the claims in the PR body against the real code. Every candidate is challenged by an independent Verifier subagent that runs the code. Every confirmed finding is posted as something to fix. Self review is supported.

To grade your own changes without posting anything, use `self-review` instead.

## Usage

- "このPRをレビューして"

```text
/github-pr-review
/github-pr-review 123
/github-pr-review 123 --auto
/github-pr-review 123 --full
```

## Arguments

| Argument    | Effect                                                                         |
| ----------- | ------------------------------------------------------------------------------ |
| `PR number` | PR to review. Defaults to the current branch's PR, or asks when there is none. |
| `--auto`    | Skip asking the user for confirmation before posting.                          |
| `--full`    | Review the whole PR instead of only the changes since the last review.         |

## Behavior

- One PR per run. The PR head is checked out detached in a dedicated worktree, and all review reads that snapshot.
- `scripts/resolve_review_range.sh` decides the review range: from the merge-base with the base branch to the PR head. For a PR stacked on another unmerged open PR, only the commits after that PR's head are reviewed. Large inputs such as the diff are passed as files in the temp directory.
- When the same PR is reviewed again, new findings are looked for only in the changes after the commit the last review covered, and each finding of the last review, plus any older one whose thread is unresolved, is checked for whether it was fixed. Findings that were not fixed are posted again, marked as not fixed since the last review and linked to the earlier finding. Problems the first review missed are not picked up, so add `--full` to review everything again. The whole PR is also reviewed when there are no new commits since the last review, when the history was rewritten, when a merge commit was added, or when changes in a dependency PR moved the point where the PR starts. `scripts/fetch_last_review.sh` finds the last review by the commit and starting point at the end of the review body.
- The review itself is done by the [`snapshot-review`](../../review/snapshot-review/README.md) skill. This skill passes the PR title and body, the change history, the diff, the snapshot, failed CI results, and earlier findings, and receives the confirmed findings. Claim is always launched.
- The chat report (`report.md`) lists the conclusion (the number of findings), the findings, and the reviewed commit, in that order. Each finding shows its location, problem, and completion conditions. The numbers match the inline comments on GitHub.
- In `body.md`, which is posted to GitHub, the summary appears directly below `# PR Review`, followed by the verdict.
- If `snapshot-review` could not run the review, the skill stops without posting, dismissing, or resolving, and reports why.
- Failed CI results are passed to `snapshot-review` as additional evidence and noted in the report.
- Earlier findings on the same PR and their replies, including resolved threads, are fetched by `scripts/fetch_prior_findings.sh` and passed to `snapshot-review`, so settled findings are not raised again.
- `scripts/render_review.py` decides the report language (`ja` or `en`) from the PR title and body. It renders the chat report (`report.md`), the inline comments (`comments.json`), and the review body posted to GitHub (`body.md`) from a findings JSON (format in `references/findings.md`).
- GitHub posts show the verdict in `body.md` as a light and dark `<picture>` badge that references SVGs in `assets/github-pr-review/`.
- For findings with complex timing or branching, expand the execution path on GitHub to see a Mermaid diagram above the numbered steps. Only GitHub gets the execution path and reproduction.
- The review body's findings table lists the location and finding. Rows with an inline comment link to its details, and reproduced findings come first. The Verdict is `REQUEST_CHANGES` with one or more findings and `APPROVE` with none. On GitHub, each reproduced finding carries its reproduction and output.
- If `jafix` is available, the skill checks the Japanese review body and each inline comment before posting.
- Before posting, the skill shows the full report and asks the user to post, revise and show again, or cancel. The question lists each finding by number, file path, line, and summary. It also includes the absolute path to `report.md`, the verdict, the review event, and the number of reviews to retire and threads to resolve. `--auto` skips this confirmation.
- Posting goes through `scripts/post_review.sh`. It creates the inline comments in a pending review first, then publishes the review with a body whose table links to them. If it fails before publishing, it deletes the pending review. A finding whose `(path, line, side)` is not in the diff cannot get an inline comment, so the review body carries its details.
- Self review is posted as a `COMMENT` event, since GitHub does not allow approving or requesting changes on your own PR. The Verdict text in the body is unchanged.
- After a successful post, earlier reviews this skill posted are retired with `scripts/retire_my_reviews.sh` and their threads are resolved (`scripts/resolve_review_threads.sh`). They are folded as outdated, and the ones that approved or requested changes are also dismissed. Reviews and threads written by hand are left as they are, since nothing checked whether they were fixed. If posting fails, nothing is retired or resolved.
- If the PR head moves during the review, confirmed findings are posted as a `COMMENT` on the reviewed commit and earlier reviews are left as they are. With no findings, nothing is posted.
- The worktree, temporary refs, and temp directory are removed at the end, including after an interruption.
- Private repository information is not written into reviews posted to public repositories.

## Dependencies

- Skill: [`snapshot-review`](../../review/snapshot-review/README.md)
- `git`, `gh`, `jq`, and Python

The full procedure lives in [SKILL.md](SKILL.md).
