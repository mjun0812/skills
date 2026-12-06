# agent-text-prune

[日本語](README_ja.md)

Audits the unstructured agent-facing text in a repository and replaces as much of it as possible with executable code, types, lints, and tests. The targets are AGENTS.md, skills, Cursor rules, and architecture and spec Markdown docs. The text that remains goes through a blinded ablation eval to check whether it earns its context window, and whatever fails the pre-registered prune rule is deleted.

The skill has `disable-model-invocation: true`. It runs only when the user names it; the running agent never picks it from the request on its own.

## Usage

```text
/agent-text-prune
```

In Codex, name it with `$agent-text-prune`.

## Behavior

- Lists every doc, rule, and skill file with its byte size. Each claim is classified as "restates code or types", "mechanically enforceable", or "irreducible judgment call".
- Moves enforceable rules into CI, lints, and tests, and deletes the dead prose. Root instructions shrink to only what automated checks cannot catch.
- Runs a blinded ablation eval on the remaining instructions and skills. It picks 1 to 2 representative real tasks and pre-registers a prune rule. It then runs three conditions that differ only in the text (full, domain-only instructions, minimal root instructions only) three times each.
- Audits the transcripts for leaks, and grades only the blinded diffs and built artifacts with a separate judge model and automated probe tests.
- Reports the scorecard, the docs and skills that were never opened, and where extra text hurt or helped, then deletes everything that fails the pre-registered prune rule.
- Recurring failure modes become tests or lints, not new prose.

The full procedure lives in [SKILL.md](SKILL.md).
