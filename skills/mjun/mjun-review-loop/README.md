# mjun-review-loop

[日本語](README_ja.md)

Have another agent review committed changes, and repeat fixing and re-reviewing until no findings remain. The agent that called the skill makes the fixes; the reviewing agent does not change files. For a single review use [`self-review`](../../review/self-review/README.md), and to handle review comments on a PR use [`github-pr-fix`](../../github/github-pr-fix/README.md).

## Usage

- 「codexにレビューさせて、指摘がなくなるまで直して」
- 「このPRでレビューloopを回して」

```text
/mjun-review-loop
/mjun-review-loop #123 --reviewer codex
/mjun-review-loop feat/login --spec .mjun/briefs/login.md --max 5
```

It can also be used through the following routes.

- [`mjun-start`](../mjun-start/README.md): choose the reviewing agent in the question asked at the start
- [`mjun-implement`](../mjun-implement/README.md): add `--external-review`. The PR is created after the loop ends
- [`mjun-orchestrate`](../mjun-orchestrate/README.md): ask the worker to use this skill or `--external-review`. The orchestrator starts the reviewing agent

## Arguments

| Argument                       | Effect                                                                                                                                                                                           |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `target`                       | A PR number or a branch name. Defaults to the current branch                                                                                                                                     |
| `--base <ref>`                 | Starting point of the first review. Defaults to the base of the open PR, or the default branch without one                                                                                       |
| `--spec <path>`                | A file with the completion conditions (a brief or a design doc)                                                                                                                                  |
| `--reviewer <agent>[:<model>]` | The reviewing agent: a name printed by `scripts/reviewer.sh list`, which lists the supported agents on the PATH. Defaults to `codex` when the calling agent is claude, and to `claude` otherwise |
| `--max <n>`                    | Maximum number of reviews. Defaults to 3. There is no limit when the request asks to continue until there are no findings                                                                        |

## Behavior

- The first review covers the whole branch. From the second on, the review covers the diff since the previous request, together with the previous findings and what was done about them. The same agent is asked each time.
- How the request is delivered depends on where the skill runs.
  - A worker of `mjun-orchestrate`: the request is handed over through `NEEDS_AGENT` in the report, and the orchestrator relays the result
  - Inside a Herdr or Rex pane: the reviewing agent is started in the adjacent pane, and the result is received as a file. The run waits for that agent to finish cleaning up before it goes on, and closes the pane when the loop ends
  - Anywhere else: the request is shown to the user, and the run waits for the result
- The agent in the adjacent pane is started with its normal permission settings. When it stops at a confirmation screen, the user is told and the run waits.
- Each finding is checked with its reproduction command, or by reading its execution path when it was not reproduced, before deciding whether to fix it or leave it. The reason for leaving a finding is recorded and passed to the next review.
- Each round of fixes is committed. If the branch has an open PR, it is also pushed.
- The loop ends when no findings remain, or when every finding of the round was left as is; the findings left and the reasons are reported. When a round changed only documentation and code comments, the loop confirms the fixes with the reproduction commands and ends without another review. Fixes to files that change behavior, such as SKILL.md or a prompt, are reviewed again. When the maximum number of reviews is reached, or when a finding with the same root cause as a fixed one appears again, the remaining findings are shown and the user is asked whether to continue.
- The requests, the review results, and what was done about each finding are kept in `.mjun/evidence/<branch name>/review-loop-<date and time>/`.

## Dependencies

- Skill: [`git-commit`](../../git/git-commit/README.md)
- Review procedure: [`self-review`](../../review/self-review/README.md). The reviewing agent is given the path of its `SKILL.md` to read. It must be installed together with this skill
- Skill used by the reviewing agent: [`snapshot-review`](../../review/snapshot-review/README.md). It must be installed for the reviewing agent
- Optional: the `herdr` or `rex` CLI, and `jq` (used to run the reviewing agent in the adjacent pane)
- On Rex, `scripts/rex.sh` of `mjun-orchestrate` is used by relative path, so `mjun-orchestrate` must be installed together with this skill
- `git`, `gh`, and `zsh`

See [SKILL.md](SKILL.md) for the full procedure.
