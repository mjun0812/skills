# mjun-implement

[日本語](README_ja.md)

Take an approved spec or brief through implementation task by task, verification against the Acceptance Criteria, commits, and delivery by the chosen method (opening a PR, local commits, or a fast-forward merge into the base branch), in one run. The main conversation handles checks, the worktree, handoff to subagents, and verification of results, while subagents do the implementation and review. To write, refine, or approve a spec, use [`mjun-specify`](../mjun-specify/README.md); a request with no spec, brief, or design doc is routed by [`mjun-start`](../mjun-start/README.md) to the kind of work it is.

## Usage

- 「#Nを実装して」
- 「このspecを実装して」
- 「実装してPRまで」

```text
/mjun-implement #123
/mjun-implement .mjun/specs/<slug> --pr
/mjun-implement .mjun/briefs/<slug>.md --no-pr
/mjun-implement docs/design.md --merge
```

## Arguments

| Argument  | Effect                                                                                                                                                                                                 |
| --------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `source`  | What to implement (required). A GitHub issue number (`#123` or `123`), a local spec directory at `.mjun/specs/<slug>`, a brief at `.mjun/briefs/<slug>.md`, or the path of a standalone Markdown file. |
| `--pr`    | Deliver the implementation as a PR.                                                                                                                                                                    |
| `--no-pr` | Do not open a PR; stop at local commits. Nothing is merged into the base branch.                                                                                                                       |
| `--merge` | Deliver by fast-forward merging into the base branch. Nothing is pushed.                                                                                                                               |

## Behavior

- The kind of source decides the mode. A local spec directory runs in spec mode; a brief or a standalone Markdown file runs in doc mode. The `kind` in a brief's frontmatter (`bug`, `refactor`, or `perf`) changes the perspective given to the implementer and the reviewer.
- An issue number is resolved by looking for an active spec with `Source: #<number>` and running in spec mode. If there is none, the request is handed to mjun-start and the skill ends. A request with no spec, brief, or design doc is also handed to mjun-start with the request attached, and the skill ends.
- The implementation never goes beyond the contract's Scope. An additional request that the contract does not cover stops the run once the current task is finished, and the skill points out that the spec has to be refined first.
- Nothing that stays in the repository or goes to GitHub contains spec-internal identifiers such as task IDs, AC numbers, or `.mjun/` paths. `scripts/check_internal_ids.sh` checks this mechanically, and any hit is rewritten.
- A subagent's claim of completion never replaces verification. The verdict comes only from the checks the main conversation ran with `scripts/run_checks.sh`, the verdicts of the reviewer and the verifier, and the main conversation's own cross-check.
- The work proceeds in this order.

  1. Confirm the content and build the task queue: in spec mode, `scripts/check_spec_format.sh` checks the format. The run stops if the spec lacks `approval: approved`, `design.md`, or `skeleton.patch`, if doc mode lacks information needed to decide the approach, or if a spec it depends on is still active. A `Status: tentative` decision, a closed issue, and changes to the issue since import are confirmed with the user. The task queue is `tasks.md` in spec mode (created from the decomposition rules if missing; a spec with 24 or fewer Acceptance Criteria becomes a single task) and an in-conversation queue in doc mode. Tasks with `Status: done` are skipped, which makes a rerun a resume. If none of `--pr`, `--no-pr`, and `--merge` is given, the choice is asked before the worktree is created.
  2. Create the worktree: a branch named `<type>/<slug>` (`<type>/<N>-<slug>` when there is an issue number) at `<repo-root>/.tmp/<repo-name>-worktrees/<branch>`. A worktree the caller prepared for this task is used as is. A symlink to the untracked `.mjun` is added. If the verification guide (`.mjun/verify/README.md`) is missing, it is written in parallel with the implementation.
  3. Implement: in spec mode, `skeleton.patch` is applied before the first task, and the run confirms that only the Acceptance Criteria tests fail. The Acceptance Criteria tests are protected by hashes during implementation and must not change. Tasks are processed one at a time. An implementer subagent writes the code and its checks, the main conversation runs the checks (`scripts/run_checks.sh`) and the mechanical review (`scripts/check_mechanical.sh`), and a reviewer subagent adversarially checks the Acceptance Criteria. A task that passes is committed by the main conversation and marked done. For decisions the task implements that pass over a simpler approach or an existing convention, or that accept a limitation or trade-off, the reason is written in the commit body. A rejected task is sent back at most twice; if it does not converge, a debugger subagent classifies the cause. A task that still cannot be resolved is marked blocked, and independent tasks continue.
  4. Clean up and verify the feature as a whole: A refactorer subagent tidies the code only when the reviewer's NOTES contain a finding that changes the structure (skipped when the run started from a brief). Then all verification commands run, and a verifier subagent with a fresh context checks each completion condition by operating the real application. The verdict is `GO`, `MANUAL_VERIFY_REQUIRED` (what a human must check is shown in the result), or a rejection (at most two rounds). Style findings that the review raised twice or more are turned into local lint.
  5. Deliver: the remaining changes are committed, the branch is resynced onto the base branch with `git rebase`, and the checks are rerun (a conflict is never resolved automatically; the run stops). `--pr` opens the PR and confirms that the body contains `Closes #N` when there is a `Source: #N`. `--no-pr` ends at the commits. `--merge` runs `git merge --ff-only` only when the main repository has the base branch checked out with no uncommitted changes, and does not push. A delivered spec or brief gets `status: done` and drops out of later lookups.
  6. Report and clean up: the result is shown as `## 実装結果` (the implementation result), covering `COMPLETE` or `PARTIAL`, the PR, the checks, the verdict and evidence per Acceptance Criterion, Blocked Tasks, and Follow-ups. The worktree this run created is cleaned up without losing work. After success with `--pr` or `--merge` the worktree and the local branch are deleted, and with `--no-pr` only the worktree is deleted. On failure or cancellation the worktree and the branch are kept and reported.

## Dependencies

- Skills: [`git-commit`](../../git/git-commit/README.md), [`github-pr-create`](../../github/github-pr-create/README.md), [`mjun-start`](../mjun-start/README.md)
- Files of other mjun-* skills read by relative path: `SKILL.md` and `templates/feature.md` of [`mjun-verify`](../mjun-verify/README.md), and `SKILL.md` and `scripts/` of [`mjun-rule-lint`](../mjun-rule-lint/README.md). These skills must be installed together with this one
- Optional: [`agent-browser`](https://github.com/vercel-labs/agent-browser), which the verifier uses to operate changes that have a screen in a real browser
- `git`, `gh`, `zsh`, `shasum`, and `tsort`. Optionally `gitleaks` (without it, the secrets check reports `NOT_RUN`)

## Source

The principles in `principles/` are based on the principles of pstack from cursor/plugins (MIT License).

See [SKILL.md](SKILL.md) for the full procedure.
