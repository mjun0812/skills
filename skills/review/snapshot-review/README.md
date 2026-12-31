# snapshot-review

[日本語](README_ja.md)

Adversarially review a snapshot prepared by a calling skill and return only verified findings to that skill. `github-pr-review` and `self-review` call it as the core of their review. Two Finder subagents with different focuses propose findings, and a Claim subagent checks the claims in the description of the change against the real code. When the calling skill passes a spec, Claim also checks the spec's completion criteria. Every candidate is challenged by an independent Verifier subagent that runs the code. Each confirmed finding is marked with whether it was reproduced.

It does not create or remove the snapshot, and it does not report or post results. To review a PR and post the review, use `github-pr-review`. To review your own changes without posting, use `self-review`.

## Usage

Users do not call this skill directly. A calling skill prepares the snapshot and the inputs, then calls it through the Skill tool.

## Inputs

The calling skill passes the following values. A value that is not passed is treated as `なし` (none).

| Input                       | Content                                                                                                                 |
| --------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| Target kind                 | `GitHub PR #123`, `Local branch changes`, and so on                                                                     |
| Purpose and description     | The PR title and body, a commit message, and so on                                                                      |
| Scope                       | A note when the review covers only part of the change                                                                   |
| Spec                        | Path of a spec file that lists the completion criteria                                                                  |
| Changed files               | File path                                                                                                               |
| Diff                        | File path                                                                                                               |
| Change history              | For example, the path of a file that lists the commits                                                                  |
| Absolute path of snapshot   | The worktree that pins the reviewed change                                                                              |
| Baseline identifier         | The commit before the change                                                                                            |
| Snapshot identifier         | The commit after the change, or a description of the snapshot's index                                                   |
| Additional evidence         | Validation results such as failed CI                                                                                    |
| Earlier findings            | Path of a file that holds earlier findings and their replies                                                            |
| Earlier findings to recheck | Path to a file with earlier findings, each checked for whether it was fixed                                             |
| Baseline of those findings  | Commit treated as the state before the change when verifying those findings                                             |
| Whether to launch Claim     | The calling skill launches Claim only when there is a description to check. Claim is launched whenever a spec is passed |

## Behavior

- When the purpose of the change is not written anywhere and the diff changes two or more behaviors, it asks the user for the purpose before the review.
- Finder, Claim, and Verifier are launched as generic subagents. Each subagent first reads [references/subagent.md](references/subagent.md). The instructions ship inside the skill, so every install method delivers the same ones.
- One Finder traces the changed code from its callers to the consumers of its results. The other changes the conditions that decide the result one at a time and compares the results.
- Claim runs the validation results, scope, and impact stated in the description and the completion criteria in the spec, and proposes the mismatches. It does not decide whether the description, the spec, or the code is right.
- Each subagent runs tests and reproduction code in its own copy exported from the snapshot to a temporary directory and never changes the snapshot.
- Candidates with the same root cause are merged, and a separate Verifier for each candidate reruns the reproduction and tries to refute it. `refuted` and `uncertain` candidates are discarded.
- When the calling skill passes earlier findings to recheck, Verifier checks whether each one was fixed, and the ones that were not are returned as confirmed findings.
- An earlier finding that was settled as deferred or declined is raised again only when this change breaks the premise of that decision.
- Every confirmed finding is returned as something to fix. Findings are not classified by severity.
- If a subagent cannot start or returns no result, it returns only the fact that the review could not run and why.

## Dependencies

- A runtime that can launch subagents
- `git`

See [SKILL.md](SKILL.md) for the full procedure.
