# mjun-implement

[日本語](README_ja.md)

Take a brief written by [`mjun-start`](../mjun-start/README.md), or a standalone design doc, through implementation, verification against the Acceptance Criteria, commits, and delivery by the chosen method (opening a PR, local commits, or a fast-forward merge into the base branch), in one run. The main conversation handles checks, the worktree, handoff to subagents, the review, and verification of results, while a subagent does the implementation. A request with neither a brief nor a design doc is routed by mjun-start to the kind of work it is.

## Usage

- 「#Nを実装して」
- 「このbriefを実装して」
- 「実装してPRまで」

```text
/mjun-implement #123 --pr
/mjun-implement .mjun/briefs/<slug>.md --no-pr
/mjun-implement docs/design.md --merge
```

## Arguments

| Argument            | Effect                                                                                                                                                 |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `source`            | What to implement (required). A GitHub issue number (`#123` or `123`), a brief at `.mjun/briefs/<slug>.md`, or the path of a standalone Markdown file. |
| `--pr`              | Deliver the implementation as a PR.                                                                                                                    |
| `--no-pr`           | Do not open a PR; stop at local commits. Nothing is merged into the base branch.                                                                       |
| `--merge`           | Deliver by fast-forward merging into the base branch. Nothing is pushed.                                                                               |
| `--external-review` | Leave the check on the real application to a review by another agent. Also enabled when the request asks for the same in prose.                        |

## Behavior

- Every source is a Markdown document, and its body is used as the contract (doc mode). The `kind` in a brief's frontmatter (`bug`, `refactor`, `perf`, or `feature`) changes the perspective given to the implementer and the one the main conversation reviews from.
- An issue number is resolved by looking in `.mjun/briefs/` for a brief with `status: active` and `Source: #<number>`. If there is none, the issue number is handed to mjun-start and the skill ends. A request with neither a brief nor a design doc is also handed to mjun-start with the request attached, and the skill ends.
- The implementation never goes beyond the scope written in the contract. An additional request that the contract does not cover stops the run once the implementer's change is committed, and the skill points out that the source has to be rewritten first.
- Nothing that stays in the repository or goes to GitHub contains internal identifiers of the work, such as `.mjun/` paths. `scripts/check_internal_ids.sh` checks this mechanically, and any hit is rewritten.
- A subagent's claim of completion never replaces verification. The verdict comes only from the checks the main conversation ran with `scripts/run_checks.sh`, the main conversation's own review and its check of the real application, and the verifier's verdicts.
- The work proceeds in this order.

  1. Confirm the content: the run stops if information needed to decide the approach is missing. Open points left in the body and a closed issue are confirmed with the user. If none of `--pr`, `--no-pr`, and `--merge` is given, the choice is asked before the worktree is created.
  2. Create the worktree: a new branch named `<type>/<slug>` (`<type>/<N>-<slug>` when there is an issue number) is created from the base branch. A worktree the caller prepared for this work is used as is. A symlink to the untracked `.mjun` is added. If the [verification guide](#verification-guide) (`.mjun/verify/README.md`) is missing, it is written in parallel with the implementation.
  3. Implement: the contract is not split in advance, and all completion conditions go to one implementer subagent. The implementer writes the code and its checks, and the main conversation runs the checks (`scripts/run_checks.sh`) and the mechanical review (`scripts/check_mechanical.sh`) and commits a change that passes. A completion condition counts as having a check only when the checks file has a line holding just its number (`# 3`) and the very next line is a command. Only when the implementer cannot finish in one go is the work so far committed and the remaining completion conditions handed to a new implementer. For implemented decisions that pass over a simpler approach or an existing convention, or that accept a limitation or trade-off, the reason is written in the commit body. When the checks cannot be passed, a debugger subagent classifies the cause. If completion conditions still cannot be met, the work up to the conditions that are met is committed and the run ends as `PARTIAL`.
  4. Review and check the real application: after the implementation, the main conversation reviews the whole branch once. It reads the diff, tries the inputs that look likely to break on the real application, and judges a suspicion only after trying it. Changes that weaken a check (a skip, a removed assert, a suppressed warning, a relaxed threshold) are picked up from the candidates the mechanical review lists and from the diff, and it judges whether the behavior that is no longer checked has a reason in the completion conditions. A moved or merged check is listed as a candidate too, so being listed is not a finding by itself. Only when a check's power to detect is in doubt does it rewrite the implementation in a copy and see whether that check fails. A verifier subagent checks completion conditions by operating the real application only when some conditions describe what a screen shows or how it is operated and their checks do not operate the real screen; it checks those conditions. The findings are fixed together in one pass. Only errors in behavior (an unmet completion condition, a regression, a change outside the scope, and so on) are sent back and checked again, and only the fixing diff is looked at (at most two rounds; if it does not converge, the debugger classifies the cause). Missing checks, convention violations, and documentation that is factually wrong are fixed and finished by passing the checks, without another review. Preferences with no convention to quote are not reported. When fixing an error in behavior, the implementer fixes the assumption that broke, not only the reported input, and compares combinations of inputs against the version before the change so that no other failure with the same cause remains. The verdict is `GO`, `MANUAL_VERIFY_REQUIRED` (what a human must check is shown in the result), or `NO-GO` (stopped without converging). Convention findings raised twice or more are turned into local lint. With `--external-review`, the main conversation does not try the real application itself; it asks another agent to run [`self-review`](../../review/self-review/README.md) with the contract as the specification. How the request is made follows the caller's instructions; without any, the request is shown to the user and the run waits for the result. Findings that require a fix are treated as errors in behavior and fixed by the same implementer, and only the fixing diff and what was done about each finding go to the re-review (at most three reviews in total). The scope, the decisions, the adequacy of the checks, and the screen checks are still done by the main conversation.
  5. Deliver: the remaining changes are committed, the branch is resynced onto the base branch with `git rebase`, and the checks are rerun (a conflict is never resolved automatically; the run stops). `--pr` opens the PR and confirms that the body contains `Closes #N` when there is a `Source: #N`. `--no-pr` ends at the commits. `--merge` runs `git merge --ff-only` only when the main repository has the base branch checked out with no uncommitted changes, and does not push. A delivered brief gets `status: done` and drops out of later lookups.
  6. Report and clean up: the result is shown as `## 実装結果` (the implementation result), covering `COMPLETE` or `PARTIAL`, the PR, the checks, the number of inputs tried on the real application, the count of verdicts on the Acceptance Criteria and the ones that did not pass when the verifier ran, the unmet completion conditions, and Follow-ups. The worktree this run created is cleaned up without losing work. After success with `--pr` or `--merge` the worktree and the local branch are deleted, and with `--no-pr` only the worktree is deleted. On failure or cancellation the worktree and the branch are kept and reported.

## Verification guide

The verification guide is the document an agent follows to launch and drive the app the way a user does. It lives in the untracked `.mjun/verify/`, and a verify-author subagent writes it once, in parallel with the implementation, when the repository has none. The main conversation and the verifier read it when they check an implemented change on the real application, and [`mjun-start`](../mjun-start/README.md) reads it when it runs a small change to check it.

```text
.mjun/verify/
├── README.md           # The guide: launch, status check, operation, evidence, cleanup, helper scripts
├── features/
│   ├── README.md       # Index of the feature map and the preconditions shared by all features
│   └── <feature>.md    # One file per feature
└── scripts/            # Helper scripts, called as `zsh <script>`
```

- The verify-author answers five points from the code and the documents: the surface the user touches, how to launch, the means of operation, the evidence available, and the isolation needed to run next to another instance. If the checkout does not build and launch untouched, it writes nothing and reports the cause, and the implementation continues without a guide.
- After writing the guide and the feature files for the three to five main features, it runs the written procedure once from start to end. Only the commands that actually ran and the results it observed are kept. Behavior that differs from what is expected is written in the feature file's notes as a suspected defect and reported without being fixed.
- It does not ask the user. A feature that needs a precondition the code does not show, such as credentials for an external service, is reported as unreachable.
- When the verdict of the implementation is `GO` or `MANUAL_VERIFY_REQUIRED`, the main conversation adds the feature of this run to the feature map. It writes only what was confirmed by operating the real application.
- Evidence such as screenshots and recorded output goes to `.mjun/evidence/<branch name>/`. The repository's `.gitignore` is not changed.

## Dependencies

- Skills: [`git-commit`](../../git/git-commit/README.md), [`github-pr-create`](../../github/github-pr-create/README.md), [`mjun-start`](../mjun-start/README.md)
- Files of other mjun-* skills read by relative path: `SKILL.md` and `principles/` of [`mjun-principles`](../mjun-principles/README.md), and `SKILL.md` and `scripts/` of [`mjun-rule-lint`](../mjun-rule-lint/README.md). These skills must be installed together with this one
- Optional: [`self-review`](../../review/self-review/README.md), used by the agent that receives the review with `--external-review`
- Optional: [`agent-browser`](https://github.com/vercel-labs/agent-browser), which the main conversation and the verifier use to operate changes that have a screen in a real browser. The verify-author also uses it to drive web and Electron apps that have no means of operation of their own
- `git`, `gh`, `zsh`, and `shasum`. Optionally `gitleaks` (without it, the secrets check reports `NOT_RUN`), and `curl` and `tmux` (the verify-author uses them to drive HTTP services and CLI or TUI apps)

See [SKILL.md](SKILL.md) for the full procedure.
