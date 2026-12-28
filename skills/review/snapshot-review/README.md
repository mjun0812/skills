# snapshot-review

[日本語](README_ja.md)

Adversarially review a snapshot prepared by a calling skill and return only verified findings to that skill. `github-pr-review` and `self-review` call it as the core of their review. Two Finder subagents with different focuses propose findings, and a Claim subagent checks the claims in the description of the change against the real code. When the calling skill passes a spec, Claim also checks the spec's completion criteria. Every candidate is challenged by an independent Verifier subagent that runs the code. Each confirmed finding is marked with whether it was reproduced.

It does not create or remove the snapshot, and it does not report or post results. To review a PR and post the review, use `github-pr-review`. To review your own changes without posting, use `self-review`.

## Usage

Users do not call this skill directly. A calling skill prepares the snapshot and the inputs, then calls it through the Skill tool.

## Inputs

The calling skill passes the following values. A value that is not passed is treated as `なし` (none).

| Input                         | Content                                                                                                                 |
| ----------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| Target kind                   | `GitHub PR #123`, `Local branch changes`, and so on                                                                     |
| Purpose and description       | The PR title and body, a commit message, and so on                                                                      |
| Scope                         | A note when the review covers only part of the change                                                                   |
| Spec                          | Path of a spec file that lists the completion criteria                                                                  |
| Changed files                 | File path                                                                                                               |
| Diff                          | File path                                                                                                               |
| Change history                | For example, the path of a file that lists the commits                                                                  |
| Absolute path of snapshot     | The worktree that pins the reviewed change                                                                              |
| Baseline identifier           | The commit before the change                                                                                            |
| Snapshot identifier           | The commit after the change, or a description of the snapshot's index                                                   |
| Additional evidence           | Validation results such as failed CI                                                                                    |
| Earlier findings              | Path of a file that holds earlier findings and their replies                                                            |
| Last findings to recheck      | Path to a file with the findings of the last review, each checked for whether it was fixed                              |
| Baseline of the last findings | Commit treated as the state before the change when verifying those findings                                             |
| Whether to launch Claim       | The calling skill launches Claim only when there is a description to check. Claim is launched whenever a spec is passed |

## Behavior

- First it restates the intent of the change in two or three sentences from the description, spec, change history, and diff, and passes it to the subagents. Findings are judged by whether that intent is broken. When the intent cannot be pinned down, it asks the user.
- Finder, Claim, and Verifier are launched as generic subagents. Each subagent first reads the instructions for its role under `references/` ([finder.md](references/finder.md), [claim.md](references/claim.md), [verifier.md](references/verifier.md)). The instructions ship inside the skill, so every install method delivers the same ones.
- One Finder traces each contract from callers to consumers. The other traces how decision inputs are computed and compares equivalent representations at boundary values. When either finds a counterexample, it tests other inputs and paths that reach the same decision.
- Finder, Claim, and Verifier may run tests and reproduction code. Each subagent runs them in its own copy exported from the snapshot to a temporary directory and never changes the snapshot. Finder attaches to each finding a reproduction that runs as is, with its output.
- Claim runs the validation, scope, and blast radius statements in the description and proposes the mismatches it observes. When a spec is passed, it runs each completion criterion from the entry point users call and proposes the criteria that are not met. Passing tests do not count as evidence that a criterion is met. It does not decide whether the description, the spec, or the code is right.
- Candidates with the same root cause are merged, preserving distinct triggers, evidence, and reproduction steps. Different causes on the same line are verified separately. No candidate is dropped before verification because of the author's intent or how unlikely it looks. Verifier reruns the reproduction itself. When reading alone cannot settle whether a passing existing test counts as a refutation, Verifier rewrites the code in question in its run copy and sees whether that test fails. A test that does not fail is not used as a refutation, and it does not confirm the candidate by itself either. `refuted` and `uncertain` candidates are discarded. Findings are confirmed in the order Finder, Claim, and Claim drops candidates that duplicate an already confirmed finding.
- When the calling skill passes the findings of the last review, Verifier checks whether each one was fixed, and the ones that were not are returned as confirmed findings.
- Every confirmed finding is returned as something to fix. Findings are not classified by severity.
- When earlier findings are passed, a candidate with the same root cause as a finding that was settled as deferred or declined is dropped before verification unless it shows that the premise of that decision has changed, so settled findings are not raised again.
- If a subagent cannot start or returns no result, it returns no confirmed findings and tells the calling skill that the review could not run and why. It never falls back to reading the diff itself.
- It returns only the confirmed findings to the calling skill. It does not report to the user, write files, or post anything.

## Dependencies

- A runtime that can launch subagents
- `git`

See [SKILL.md](SKILL.md) for the full procedure.
