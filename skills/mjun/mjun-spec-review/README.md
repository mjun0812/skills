# mjun-spec-review

[日本語](README_ja.md)

Check the facts about the existing code that a spec relies on, in a fresh context separate from the conversation that wrote it, and return to the chat only the mismatches backed by a line of code. The author trusts their own research, so they cannot notice where their assumptions and the code disagree. The skill only reads files and never changes the spec, the design, or the code.

To settle a spec's open branches through a conversation with a human, use [`mjun-grilling`](../mjun-grilling/README.md). To review a code diff, use [`self-review`](../../review/self-review/README.md).

## Usage

- 「このspecをレビューして」
- 「#Nの仕様を検査して」
- 「specがコードと食い違っていないか見て」

```text
/mjun-spec-review
/mjun-spec-review .mjun/specs/<slug>
/mjun-spec-review #123
/mjun-spec-review pr#45
```

Other skills may also call it as a pre-approval spec review.

## Arguments

| Argument | Effect                                                                                                                                                                                                                                                                                  |
| -------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `source` | What to review (optional). One of `.mjun/specs/<slug>` (a file path under it also works), an issue number (`#123` or `123`), a PR number (`pr#45` or a PR URL), or the path of a Markdown file that holds a design. When omitted, the design or plan in the conversation is the target. |

## Behavior

- The skill looks only at consistency with the existing code. A finding must rest on a `file:line` in the real code and a quotation of that line. Angles that compare documents with each other, and concerns that the code cannot settle, are not raised.
- The other checks belong to the following.
  - The format of the spec, whether the AC tests are in the skeleton, overlaps between its Change Outline and those of other active specs, and whether the handling of existing data is written down: `scripts/check_spec_format.sh` of `mjun-implement`
  - Divergence from what the source asked for, and mismatches between a human's decision and the text: the human who reads the decision sheet and approves it
  - Doubts about whether the design works: the skeleton and AC tests, prototypes, and minimal implementation in [`mjun-specify`](../mjun-specify/README.md)
  - The structure of the implementation and the task breakdown: the reviewer of the implementation, and re-breakdown during implementation

The procedure has three phases.

1. Collecting the material. The reviewer cannot read this conversation, so this phase gathers the contract (requirements, constraints, scope), the implementation design, and the list of human-owned decisions. How the material is taken depends on the form of the source.
   - Spec mode (`.mjun/specs/<slug>`): `spec.md` is the contract, and `design.md` and `skeleton.patch` (the AC tests and the skeleton) are the implementation design. The skill also runs `scripts/check_spec_format.sh` of `mjun-implement` and treats each output line as a format finding.
   - Issue number: if an imported spec with `status: active` exists, it is handled in spec mode. Otherwise issue mode reads the body and comments with `gh issue view`, and a projected decision sheet with Acceptance Criteria, if present, becomes the contract.
   - PR number: the issue number is taken from `Closes #N` or similar in the PR body and resolved as an issue number. If none can be taken, the skill stops. The code diff of the PR is not read.
   - Markdown path (doc mode): the statements of requirements, constraints, and scope are the contract, and the statements of the implementation approach are the implementation design.
   - Not specified (conversation mode): the design or plan in the conversation is written out as a contract and an implementation design. If there is no material, the skill stops.
   - If `gh` fails, the skill stops and reports the error.
2. Review by a reviewer. One fresh-context subagent is launched with read-only access (Read / Glob / Grep). It reads the code to check what the design says about the existing code. The main conversation reads the line each finding cites and keeps only the findings whose quotation exists. A finding whose quotation exists is not dropped on the grounds of the author's intent.
3. Output. Only the kept findings are written to the chat, and nothing is saved to a file. Format findings come first, then code findings. The response ends with one structured block that has `SOURCE`, `VERDICT`, `FINDINGS`, `HUMAN_DECISION_CONFLICTS`, and `SUMMARY`. `VERDICT` is `PASS` only when `FINDINGS` is empty; otherwise it is `NEEDS_FIXES`. A finding where a human's decision disagrees with a fact in the code is also listed in `HUMAN_DECISION_CONFLICTS`. Anything that could not be examined is written in `SUMMARY`. When called from another skill, the skill returns to the caller's procedure after printing the block.

## Dependencies

- Skills: no skill is called through the Skill tool. It does read `scripts/check_spec_format.sh` of [`mjun-implement`](../mjun-implement/README.md) by relative path (it checks the format of the spec in spec mode), so that skill must be installed together at the same level.
- `git` and zsh. `gh` when the source is an issue or PR number. `check_spec_format.sh` uses `awk`, `grep`, `cut`, and `sort`

See [SKILL.md](SKILL.md) for the full procedure.
