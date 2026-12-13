# github-pr-review

[日本語](README_ja.md)

Adversarially review a GitHub Pull Request and post only verified findings as a review report plus inline comments. The review is shown for confirmation before posting; with `--auto` it is posted without asking. Working from a snapshot worktree of the PR head, two Finder subagents with different focuses propose findings and a Claim subagent checks the claims in the PR body against the real code. Every candidate is challenged by an independent Verifier subagent that runs the code. Each confirmed finding gets an impact and a confidence that shows whether it was reproduced. Findings reproduced with a medium or higher impact, and findings with a high impact even when not reproduced, are posted as required changes; the other confirmed findings are posted as reference findings. It also shows the impact of the whole change as one level (high, medium, or low) with a short paragraph. Self review is supported.

To grade your own changes without posting anything, use `self-review` instead.

## Usage

- "このPRをレビューして"

```text
/github-pr-review
/github-pr-review 123
/github-pr-review 123 --auto
```

## Arguments

| Argument    | Effect                                                                         |
| ----------- | ------------------------------------------------------------------------------ |
| `PR number` | PR to review. Defaults to the current branch's PR, or asks when there is none. |
| `--auto`    | Skip asking the user for confirmation before posting.                          |

## Behavior

- One PR per run. The PR head is checked out detached in a dedicated worktree, and all review reads that snapshot.
- `scripts/resolve_review_range.sh` decides the review range: from the merge-base with the base branch to the PR head. For a PR stacked on another unmerged open PR, only the commits after that PR's head are reviewed. Large inputs such as the diff are passed as files in the temp directory.
- The review itself is done by the [`snapshot-review`](../../review/snapshot-review/README.md) skill. This skill passes the PR title and body, the change history, the diff, the snapshot, failed CI results, and earlier findings, and receives the confirmed findings and the impact of the whole change. Claim is always launched. Confidence is "High" for findings Verifier reproduced and "Medium" for those it only traced through the code.
- In `report.md` and `body.md`, the summary appears directly below `# PR Review`, followed by the verdict. The `## Change impact` section (`## 変更の影響` in Japanese) follows the verdict. If `snapshot-review` returns none, the section is omitted. The impact of the whole change does not change the Verdict.
- If `snapshot-review` could not run the review, the skill stops without posting, dismissing, or resolving, and reports why.
- Failed CI results are passed to `snapshot-review` as additional evidence and noted in the report summary.
- Earlier findings on the same PR and their replies, including resolved threads, are fetched by `scripts/fetch_prior_findings.sh` and passed to `snapshot-review`, so settled findings are not raised again.
- `scripts/render_review.py` decides the report language (`ja` or `en`) from the PR title and body. It renders the full chat report (`report.md`), the inline comments (`comments.json`), and the review body posted to GitHub (`body.md`) from a findings JSON (format in `references/findings.md`).
- GitHub posts use light and dark `<picture>` badges that reference SVGs in `assets/github-pr-review/`. In `body.md`, badges show the overall change impact and verdict. Each finding's impact and confidence appear as badges in the inline comments in `comments.json` and in the details that `body.md` includes for findings outside the diff. The assessments in `report.md` and the findings table cells in `body.md` use text.
- For findings with complex timing or branching, expand the execution path on GitHub to see a Mermaid diagram above the numbered steps. The chat report keeps the numbered steps without the diagram.
- The review body's findings table lists the location, finding, impact, and confidence. Rows with an inline comment link to its details. Rows are ordered by impact from high to low, and reproduced findings come first within the same impact. The Verdict is `REQUEST_CHANGES` with one or more required changes and `APPROVE` with none. Reference findings appear in the report and inline comments but do not change the Verdict. Each reproduced finding carries its reproduction and output.
- If `jafix` is available, the skill checks the Japanese review body and each inline comment before posting.
- Before posting, the skill shows the Verdict, the full report, and the number of reviews to dismiss and threads to resolve. The user then chooses to post, revise and show again, or cancel. `--auto` skips this confirmation.
- Posting goes through `scripts/post_review.sh`. It creates the inline comments in a pending review first, then publishes the review with a body whose table links to them. If it fails before publishing, it deletes the pending review. A finding whose `(path, line, side)` is not in the diff cannot get an inline comment, so the review body carries its details.
- Self review is posted as a `COMMENT` event, since GitHub does not allow approving or requesting changes on your own PR. The Verdict text in the body is unchanged.
- After a successful post, earlier reviews by the same reviewer are dismissed (`scripts/dismiss_my_reviews.sh`) and their threads are resolved (`scripts/resolve_review_threads.sh`). If posting fails, nothing is dismissed or resolved.
- If the PR head moves during the review, confirmed findings are posted as a `COMMENT` on the reviewed commit and earlier reviews are left as they are. With no findings, nothing is posted.
- The worktree, temporary refs, and temp directory are removed at the end, including after an interruption.
- Private repository information is not written into reviews posted to public repositories.

## Dependencies

- Skill: [`snapshot-review`](../../review/snapshot-review/README.md)
- `git`, `gh`, `jq`, and Python

The full procedure lives in [SKILL.md](SKILL.md).
