# mjun-start

[日本語](README_ja.md)

Route a development request to one of five kinds (small change, bug fix, refactoring, performance improvement, new feature) and carry it out with a process as heavy as that kind needs. Each kind has different things to protect, so running everything through one process would slow down light work and miss the checks specific to each kind. Use [`mjun-implement`](../mjun-implement/README.md) when you only need to implement a brief that is already written.

## Usage

- 「これを直して」
- 「この不具合を修正して」
- 「ここを整理して」
- 「遅いので速くして」
- 「この機能を足して」

It is also used when [`mjun-implement`](../mjun-implement/README.md) hands over a request that does not fit its premises.

```text
/mjun-start #123
/mjun-start ログイン時に500エラーが返るのを直して
```

## Behavior

- Routes the request to one of five kinds. It reads only as much code as the decision needs, tells you the chosen kind and the reason in one line, and proceeds without asking for confirmation. It asks, with a reason, only when the kind is genuinely unclear.

  | Kind         | What it protects                                                                               | How it proceeds                                                                                                                       |
  | ------------ | ---------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
  | Small change | Speed and not breaking existing behavior                                                       | Fixes it inside this skill without subagents                                                                                          |
  | Bug fix      | Finding the cause, reproducing it, and preventing recurrence                                   | Writes a brief and hands it to `mjun-implement` in doc mode                                                                           |
  | Refactoring  | Leaving behavior unchanged                                                                     | Writes a brief and hands it to `mjun-implement` in doc mode                                                                           |
  | Performance  | Confirming by measurement                                                                      | Fixes the target and the measurement method, measures the current value, writes a brief, and hands it to `mjun-implement` in doc mode |
  | New feature  | Deciding what humans must decide, and writing the completion conditions as failing tests first | Writes a `kind: feature` brief and hands it to doc mode of `mjun-implement`                                                           |

- The boundaries that are easy to get wrong are these.
  - A fix for incorrect behavior is a bug fix even when the fix is one line, because keeping a reproduction test is what supports the quality of a bug fix.
  - A defect whose "correct behavior" is not fixed by any document, code, or test is a specification decision, so it is a new feature.
  - A small change is limited to cases where one module changes, the format of persisted data and existing public behavior stay the same, and no decision is left for a human. If any of these fails, use the kind that fits. A change to the format of persisted data is a new feature even when it is small.
  - Large work (expected to have more than 24 completion conditions, or a refactoring that spreads beyond one module) is also written as one brief. `mjun-implement` implements it on one branch without splitting the brief. Because a wrong scope is costly to redo, after writing the brief it shows the completion conditions and the scope and confirms them once, even when no decision is left for a human.
  - A request that mixes kinds is split and done in order when it can be split, and otherwise handled as the heavier kind.
- When the request is an Issue number, it fetches the Issue with `gh issue view` and stops if it is closed. If an active brief under `.mjun/briefs/` has `Source: #N`, the work continues that brief and goes to `mjun-implement`.
- The post-implementation step (open a PR, stop at a commit, and so on) is taken from the request when the request states it, and asked once at the start only when it does not. For a small change you choose from "create a PR / stop at a commit", and otherwise from `--pr` / `--no-pr` / `--merge` of `mjun-implement`. Without a GitHub remote, the PR option is not offered.
- Except for a small change, the same screen also asks whether to finish the review inside the implementation or to repeat it with another agent until no findings remain ([`mjun-review-loop`](../mjun-review-loop/README.md)). Inside Herdr or Rex, agents on the PATH (`codex`, `claude`, `opencode`, `agy`, and so on) of a different kind from the calling agent are listed as options, as many as fit in four options in total, and the chosen agent is started in the adjacent pane. Other agents, and a model, can be given as free input in the form `codex:<model>`. The chosen agent is passed to `mjun-implement` together with `--external-review`. In a repository whose recent PRs were reviewed by a review bot (the Codex or cubic GitHub App), leaving the review to that bot after the PR is opened is also an option, passed as `--pr-review`. It is not asked when the request already states it or when running as a worker of `mjun-orchestrate`; the request is followed.
- A small change is fixed without subagents in this order.
  1. Create a dedicated worktree from the current commit. Reuse a clean linked worktree prepared for this task on a non-base branch. Ask first if the target files have uncommitted changes. Keep the worktree and report its path and branch.
  2. Points the request leaves open are decided from the code and documents, and noted. When new behavior is added, a test that checks it through the public interface is written before the fix and confirmed to fail. No test is written for a wording or setting-value change.
  3. Fix the requested scope until the test from step 2 passes. If a touched file has an existing violation of the repository's conventions, fix it as far as that is possible without changing behavior. Document the new behavior in user-facing docs such as the README.
  4. Run the lint, type checks, and tests relevant to the change, chosen from the repository's automation (CI config, task runner, manifests). If `.mjun/lint/` exists, the local lint is added too.
  5. When new behavior is added, run the app once and observe the behavior as in the request's example.
  6. Check that no `.mjun/` path is left in the repository, and reread the diff.
  7. Commit with `git-commit`. When the request asks for a review by another agent, call `mjun-review-loop`. When creating a PR, call `github-pr-create` next.
  8. List the decisions it made, one per line, in the report.
- For every kind except a small change, it writes the facts collected from the request into `.mjun/briefs/<slug>.md` and hands it to `mjun-implement`. The brief's `完了条件` (completion criteria) is the definition of success, and `範囲` (scope) bounds what may be changed. What is collected for each kind is below. The brief is kept after the work ends, and `mjun-implement` appends a Run Log to it.
  - Before writing the brief, it checks only the technical assumptions that would change the approach if they were wrong (how an API or library behaves, what existing code outputs, the shape of stored data) with the smallest run that can check them, and writes the command and the result in the brief's background.
  - The completion criteria hold only the results specific to the work. That existing tests, lint, and build pass is not written, because `mjun-implement` checks it every time with the repository's canonical validation commands.
  - Bug fix: reproduction steps, the expected behavior and its basis, the actual behavior, and a guess at the cause.
  - Refactoring: the purpose and the behavior that must not change.
  - Performance: the measurement method, the current value, and the target value. If the request has no target value, it shows the current value and asks a human.
  - New feature: the purpose, the decisions made, and the completion conditions. Before writing the brief, it reads three design principles (`redesign-from-first-principles`, `foundational-thinking`, and `model-the-domain` of [`mjun-principles`](../mjun-principles/README.md)) and decides in the brief whether to extend the existing structure or reorganize it. Each completion condition is written so that one test fails before the change and passes after it. Only when a decision is left for a human does it show the list of completion conditions and the decisions to confirm. When the options differ in how they look or feel, it first prototypes each one with throwaway code and attaches the output or a screenshot, made from the same real data, to each option. When the feature changes the format of persisted data and the request does not say how to handle the existing data, it asks the human, recommending the option that keeps the existing data and older versions working.
- When the premise of the chosen kind breaks during the work, it switches to a heavier kind automatically, says so with the reason in one line, and continues.
  - A small change that turns out to fix incorrect existing behavior becomes a bug fix.
  - A case where existing behavior has to change, the bug's "correct behavior" is not decided, a small change falls outside its conditions, or `mjun-implement` stops on a contradiction between the contract and reality or on a gap in the brief becomes a new feature.
- The final report includes the chosen kind and the reason, how the kind was switched if it was, the result (the PR URL or commits), and the path of the brief.

## Dependencies

- Skills: [`mjun-implement`](../mjun-implement/README.md), [`mjun-review-loop`](../mjun-review-loop/README.md), [`git-commit`](../../git/git-commit/README.md), [`github-pr-create`](../../github/github-pr-create/README.md)
- It reads `templates/kind-*.md`, `scripts/run_checks.sh`, and `scripts/check_internal_ids.sh` of `mjun-implement`, `scripts/run_local_lint.sh` of [`mjun-rule-lint`](../mjun-rule-lint/README.md), and `principles/` of `mjun-principles`, by relative path, so `mjun-implement`, `mjun-rule-lint`, and `mjun-principles` must be installed together
- `git`, `zsh`, `mktemp`, and `gh` (to fetch Issues and to check for a GitHub remote)

See [SKILL.md](SKILL.md) for the full procedure.
