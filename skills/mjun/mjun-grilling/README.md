# mjun-grilling

[日本語](README_ja.md)

Resolve the decisions that remain in a plan, design, or spec by asking the user. Only the judgments that research cannot settle (value judgments, scope, trade-offs) are left to the user, and the agent gathers the facts first. The skill has a whole-design mode, which covers the entire design, and a specified-decision mode, which resolves only the Human-owned decisions passed in by a caller such as [`mjun-specify`](../mjun-specify/README.md). It does not update documents such as specs or issues, and returns the decisions to the caller or the conversation.

Use [`grill-self`](../../planning/grill-self/README.md) when the agent should decide on its own without asking.

## Usage

- "計画を詰めて"
- "計画を改善して"
- "設計を厳しく問い詰めて"
- "grillして"

When a calling skill passes Human-owned decisions, the skill runs in the specified-decision mode.

```text
/mjun-grilling
```

## Behavior

- Before asking, the skill checks the following, as far as they relate to the topic. It does not ask the user what research can answer.
  - The codebase, existing conventions, and documents
  - The glossary `CONTEXT.md` (the one at the repo root if present, otherwise `.mjun/CONTEXT.md`)
  - ADRs (`docs/adr/` or `.mjun/adr/`; the location is set by the shared recording rules of `mjun-specify`)
  - The `## Decisions` section of the target spec's `design.md`
- Superseded or deprecated ADRs and decisions with `Status: tentative` are not treated as settled conventions. A term conflict or a contradiction with a valid ADR becomes a topic to ask about.
- Each question comes with options, a recommended answer, and the reason for it.
- For topics about the format of persisted data, the recommendation is the option under which existing data, and the older versions and other tools that read it, keep working as before. An option that breaks them is recommended only when no compatible option meets the requirement, and the option's description states what happens to the older versions and other tools.
- Only topics whose prerequisites are resolved are asked. Independent topics are asked together in one round. If there is a limit on the number of questions per round, the excess goes into the same round and follows in order, starting with those that other topics depend on.
- If the environment can present multiple-choice questions to the user, the skill uses it. Otherwise it presents the Template in SKILL.md (`### Round`, `#### Q`, options, recommendation, reason) and waits for a reply.
- The whole-design mode (default) covers the plan, design, or existing spec in the conversation.
  - The topics are held as a design tree (a tree of decisions derived from a single decision). The frontier, the set of topics whose prerequisite decisions are all resolved and can be asked now, is asked together in one round. The answers update the tree, and the next round is built from the topics that became askable.
  - Topics that need research on files, code, or external specifications are delegated to a SubAgent, and the rest of the frontier is asked without waiting for the result. When the result arrives, its downstream topics join the frontier.
  - The skill ends when the frontier is empty, and does not propose ending before then. If the user asks to continue, the skill starts over from identifying topics.
  - At the end, the answer history is summarized so that each question maps to its answer, and no topic is left assumed without confirming with the user. The skill does not move on to carrying out the decisions (implementation or document updates) until the user confirms a shared understanding.
- The specified-decision mode resolves only the Human-owned decisions passed in by a caller.
  - It receives the topic, options, and research results for each decision. An adopted proposal from the agent, if attached, is treated as the recommendation. It researches further only when the given results are insufficient. A decision whose options change with the answer to another decision is asked after that answer is obtained. It does not widen to other topics.
  - After getting the answers, it returns a `## Resolution` block per decision (`Decision`, `Owner: human`, `Result`, `Rationale`, `Remaining uncertainty`) to the caller. If no uncertainty remains, it writes "なし".
  - After returning, it does not end the turn and goes back to the rest of the caller's procedure.

## Dependencies

- Skill: no other skill is called through the Skill tool. [`mjun-specify`](../mjun-specify/README.md) calls this skill as the caller, in the specified-decision mode.
- The skill reads `references/glossary_and_adr.md` of `mjun-specify` by the relative path `../mjun-specify/references/`, so [`mjun-specify`](../mjun-specify/README.md) must be installed together.
- No CLI is required.
- Optional: a feature that presents multiple-choice questions to the user.

See [SKILL.md](SKILL.md) for the full procedure.
