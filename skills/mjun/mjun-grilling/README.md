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

- The skill researches the code and documents before asking, and does not ask the user what research can answer. When a term in the plan conflicts with the glossary `CONTEXT.md` (at the repo root, otherwise `.mjun/CONTEXT.md`), it becomes a question.
- Each question comes with options, a recommendation, and the reason for it. For questions that change the format of saved data, the recommendation is the option under which existing data and older versions keep working.
- The questions that can be asked now are asked together, and questions that make sense only after another answer is settled wait for the next round.
- If the environment can present multiple-choice questions to the user, the skill uses it. Otherwise it writes the options, recommendation, and reason in the reply and waits for an answer.
- When no decision is left open, the skill lists the decision for each question, confirms the list, and ends there. It does not move on to implementation or document updates even after the confirmation.

## Dependencies

- Skill: no other skill is called through the Skill tool.
- No CLI is required.
- Optional: a feature that presents multiple-choice questions to the user.

See [SKILL.md](SKILL.md) for the full procedure.
