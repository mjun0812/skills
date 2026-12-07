# mjun-spec-review

[日本語](README_ja.md)

Adversarially review a spec in a fresh context, separate from the conversation that wrote it, and return only the findings that survive verification to the chat. The skill treats the author's decisions and reasoning as unverified hypotheses and checks them against the original source, ADRs, the glossary, other active specs, and the existing code, looking for mismatches that should be resolved before approval or implementation. It only reads files and never changes the spec, the design, the decisions, or the code.

To settle a spec's open branches through a conversation with a human, use [`mjun-grilling`](../mjun-grilling/README.md). To review a code diff, use [`self-review`](../../review/self-review/README.md).

## Usage

- 「このspecをレビューして」
- 「#Nの仕様を検査して」
- 「specがコードやADRと食い違っていないか見て」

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

- A finding must rest on evidence that exists outside the spec: a `file:line` in the real code, the original source, ADRs, the glossary, existing documents, or another spec. A decision made by a human also counts. Concerns based only on comparing statements inside the spec, or on general principles, are not raised. The exception is a design that changes a persistent data format: how existing data is handled is checked before approval even when the only evidence is the design text. Task breakdown is not reviewed.
- Strictness goes into the breadth of the search and the depth of the refutation, never into lowering the evidence bar for a finding.

The procedure has four phases.

1. Collecting the material. The reviewer and the verifier cannot read this conversation, so this phase gathers the contract (requirements, constraints, scope), the implementation design, the decision history, the original source, the list of human-owned decisions, and the paths of reference documents. How the material is taken depends on the form of the source.
   - Spec mode (`.mjun/specs/<slug>`): `spec.md` is the contract and `design.md` is the implementation design. When `spec.md` has `Source: #N`, the body and comments of that issue become the original source. The skill also runs `scripts/check_spec_format.sh` of `mjun-implement` and treats each output line as a format finding.
   - Issue number: if an imported spec with `status: active` exists, it is handled in spec mode. Otherwise issue mode reads the body and comments with `gh issue view`, and a projected decision sheet with Acceptance Criteria, if present, becomes the contract and the decision history.
   - PR number: the issue number is taken from `Closes #N` or similar in the PR body and resolved as an issue number. If none can be taken, the skill stops. The code diff of the PR is not read.
   - Markdown path (doc mode): the statements of requirements, constraints, and scope are the contract, and the statements of the implementation approach are the implementation design.
   - Not specified (conversation mode): the design or plan in the conversation is written out as a contract and a design body. If there is no material, the skill stops.
   - In every mode, it also collects the paths of the glossary `CONTEXT.md`, the ADRs, and the other active specs. If `gh` fails, the skill stops and reports the error.
2. Finding candidates with a reviewer. One fresh-context subagent is launched with read-only access (Read / Glob / Grep). It looks from six angles: divergence from the source, conflict with ADRs and the glossary, conflict with other active specs, consistency with the existing code, handling of persistent data, and contradiction with human-owned decisions. Whether to keep a candidate is decided in the next phase, so missing nothing comes first, and no candidate is dropped on the grounds of the author's intent.
3. Refutation with a verifier. All candidates go to a single verifier subagent, which looks for reasons each one is wrong. It may only read inside the repository and run read-only `git` commands. Only `confirmed` candidates become findings; `refuted` and `uncertain` ones are discarded. When the evidence of a finding is a `file:line`, the parent reads that line and keeps the finding only if the quotation exists and matches the claim.
4. Output. Only the confirmed findings are written to the chat, and nothing is saved to a file. Format findings come first, then findings in order of the angle number. The response ends with one structured block that has `SOURCE`, `VERDICT`, `FINDINGS`, `HUMAN_DECISION_CONFLICTS`, and `SUMMARY`. `VERDICT` is `PASS` only when `FINDINGS` is empty and `HUMAN_DECISION_CONFLICTS` is none; otherwise it is `NEEDS_FIXES`. Anything that could not be examined is written in `SUMMARY`. When called from another skill, the skill returns to the caller's procedure after printing the block.

## Dependencies

- Skills: no skill is called through the Skill tool. It does read files of the following two skills by relative path, so they must be installed together at the same level.
  - [`mjun-implement`](../mjun-implement/README.md): `scripts/check_spec_format.sh` (checks the format of the spec in spec mode)
  - [`mjun-specify`](../mjun-specify/README.md): `references/glossary_and_adr.md` (how to decide where ADRs and the glossary live)
- `git` and zsh. `gh` when the source is an issue or PR number. `check_spec_format.sh` uses `awk`, `grep`, and `sort`

See [SKILL.md](SKILL.md) for the full procedure.
