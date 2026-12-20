# mjun-grilling

[日本語](README_ja.md)

Resolve the decisions that remain in a plan or design by asking the user. Only the judgments that research cannot settle (value judgments, scope, trade-offs) are left to the user, and the agent gathers the facts first. It does not update documents such as plans or issues, and returns the decisions to the conversation.

Use [`grill-self`](../../planning/grill-self/README.md) when the agent should decide on its own without asking.

## Usage

- "計画を詰めて"
- "計画を改善して"
- "設計を厳しく問い詰めて"
- "grillして"

```text
/mjun-grilling
```

## Behavior

- Before asking, the skill checks the following, as far as they relate to the topic. It does not ask the user what research can answer.
  - The codebase, existing conventions, and documents
  - The glossary `CONTEXT.md` (the one at the repo root if present, otherwise `.mjun/CONTEXT.md`)
- A term conflict becomes a topic to ask about.
- Each question comes with options, a recommended answer, and the reason for it.
- For topics about the format of persisted data, the recommendation is the option under which existing data, and the older versions and other tools that read it, keep working as before. An option that breaks them is recommended only when no compatible option meets the requirement, and the option's description states what happens to the older versions and other tools.
- Only topics whose prerequisites are resolved are asked. Independent topics are asked together in one round. If there is a limit on the number of questions per round, the excess goes into the same round and follows in order, starting with those that other topics depend on.
- If the environment can present multiple-choice questions to the user, the skill uses it. Otherwise it presents the Template in SKILL.md (`### Round`, `#### Q`, options, recommendation, reason) and waits for a reply.
- It covers the plan or design in the conversation.
  - The topics are held as a design tree (a tree of decisions derived from a single decision). The frontier, the set of topics whose prerequisite decisions are all resolved and can be asked now, is asked together in one round. The answers update the tree, and the next round is built from the topics that became askable.
  - Topics that need research on files, code, or external specifications are delegated to a SubAgent, and the rest of the frontier is asked without waiting for the result. When the result arrives, its downstream topics join the frontier.
  - The skill ends when the frontier is empty and no research is still pending, and does not propose ending before then. While research is pending, it waits for the result even if the frontier is empty. If the user asks to continue, the skill starts over from identifying topics.
  - At the end, the answer history is summarized so that each question maps to its answer, and no topic is left assumed without confirming with the user. The skill does not move on to carrying out the decisions (implementation or document updates) until the user confirms a shared understanding.

## Dependencies

- Skill: no other skill is called through the Skill tool.
- No CLI is required.
- Optional: a feature that presents multiple-choice questions to the user.

See [SKILL.md](SKILL.md) for the full procedure.
