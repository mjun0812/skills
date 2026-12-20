# snapshot-review

[日本語](README_ja.md)

Adversarially review a snapshot prepared by a calling skill and return only verified findings to that skill. `github-pr-review` and `self-review` call it as the core of their review. Two Finder subagents with different focuses propose findings, and a Claim subagent checks the claims in the description of the change against the real code. When the calling skill passes a spec, Claim also checks the spec's completion criteria. Every candidate is challenged by an independent Verifier subagent that runs the code. Each confirmed finding gets an impact and a mark that shows whether it was reproduced, and is classified as a required change or a reference finding. It also returns the impact of the whole change as one level (high, medium, or low) with a short paragraph.

It does not create or remove the snapshot, and it does not report or post results. To review a PR and post the review, use `github-pr-review`. To review your own changes without posting, use `self-review`.

## Usage

Users do not call this skill directly. A calling skill prepares the snapshot and the inputs, then calls it through the Skill tool.

## Inputs

The calling skill passes the following values. A value that is not passed is treated as `なし` (none).

| Input                     | Content                                                                                                                 |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------- |
| Target kind               | `GitHub PR #123`, `Local branch changes`, and so on                                                                     |
| Purpose and description   | The PR title and body, a commit message, and so on                                                                      |
| Spec                      | Path of a spec file that lists the completion criteria                                                                  |
| Changed files             | File path                                                                                                               |
| Diff                      | File path                                                                                                               |
| Change history            | For example, the path of a file that lists the commits                                                                  |
| Absolute path of snapshot | The worktree that pins the reviewed change                                                                              |
| Baseline identifier       | The commit before the change                                                                                            |
| Snapshot identifier       | The commit after the change, or a description of the snapshot's index                                                   |
| Additional evidence       | Validation results such as failed CI                                                                                    |
| Earlier findings          | Path of a file that holds earlier findings and their replies                                                            |
| Whether to launch Claim   | The calling skill launches Claim only when there is a description to check. Claim is launched whenever a spec is passed |

## Behavior

- First it restates the intent of the change in two or three sentences from the description, spec, change history, and diff, and passes it to the subagents. Findings are judged by whether that intent is broken. When the intent cannot be pinned down, it asks the user.
- Finder, Claim, and Verifier are launched as generic subagents. Each subagent first reads the instructions for its role under `references/` ([finder.md](references/finder.md), [claim.md](references/claim.md), [verifier.md](references/verifier.md)). The instructions ship inside the skill, so every install method delivers the same ones.
- One Finder traces each contract from callers to consumers. The other traces how decision inputs are computed and compares equivalent representations at boundary values. When either finds a counterexample, it tests other inputs and paths that reach the same decision.
- Finder, Claim, and Verifier may run tests and reproduction code. Each subagent runs them in its own copy exported from the snapshot to a temporary directory and never changes the snapshot. Finder attaches to each finding a reproduction that runs as is, with its output.
- Claim runs the validation, scope, and blast radius statements in the description and proposes the mismatches it observes. When a spec is passed, it runs each completion criterion from the entry point users call and proposes the criteria that are not met. Passing tests do not count as evidence that a criterion is met. It does not decide whether the description, the spec, or the code is right.
- Candidates with the same root cause are merged, preserving distinct triggers, evidence, and reproduction steps. Different causes on the same line are verified separately. No candidate is dropped before verification because of the author's intent or how unlikely it looks. Verifier reruns the reproduction itself. When reading alone cannot settle whether a passing existing test counts as a refutation, Verifier rewrites the code in question in its run copy and sees whether that test fails. A test that does not fail is not used as a refutation, and it does not confirm the candidate by itself either. `refuted` and `uncertain` candidates are discarded and only their counts are returned. Finder and Claim attach a proposed impact to each candidate, and Verifier decides the impact of a `confirmed` candidate on its own. Impact is high, medium, or low; when unsure, Verifier picks the lower one. Findings are confirmed in the order Finder, Claim, and Claim drops candidates that duplicate an already confirmed finding.
- Confirmed findings reproduced with a medium or higher impact, and confirmed findings with a high impact even when not reproduced, are required changes. The other confirmed findings are reference findings.
- When earlier findings are passed, a candidate with the same root cause as a finding that was settled as deferred or declined is dropped before verification unless it shows that the premise of that decision has changed, so settled findings are not raised again.
- Apart from its candidates, Finder reports the impact of the whole change as one level (high, medium, or low) with a short paragraph of reasons. The impact of a finding is the size of the harm a problem causes, whereas the impact of the whole change is how far the change reaches in the repository. High is a change to the format of stored data, to how authentication, permissions, or secrets are handled, to the compatibility of a public interface, or to the configuration of release, CI, or deploy. Medium is a change to the behavior of an existing feature that code outside the diff uses. Low is a change whose effect stays inside the changed places. The skill takes the higher level of the two Finders and writes a paragraph of at most three sentences from both of their paragraphs. If only one Finder reports a level, its level and paragraph are used; if neither does, no impact of the whole change is returned. It never makes up a level or paragraph the Finders did not report. The impact of the whole change is not passed to Verifier.
- If a subagent cannot start or returns no result, it returns no confirmed findings and tells the calling skill that the review could not run and why. It never falls back to reading the diff itself.
- It returns the restated intent, the confirmed findings, the impact of the whole change, and the counts of discarded candidates to the calling skill. It does not report to the user, write files, or post anything.

## Dependencies

- A runtime that can launch subagents
- `git`

See [SKILL.md](SKILL.md) for the full procedure.
