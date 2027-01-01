# experiment-plan

[日本語](README_ja.md)

Interview the user about a machine learning experiment (training or evaluating a model) and save the result as an experiment plan to `.mjun/experiments/YYYYMMDD_<slug>.md`, copied from `templates/template_experiment_plan.md`. The plan fixes the purpose, a falsifiable hypothesis, and the judgment criteria before the experiment runs, so that results and discussion can be added afterwards.

For general plans or designs, use [`grill-me`](../grill-me/README.md) or [`grill-self`](../grill-self/README.md) instead. This skill is also not for marking a plan complete or filling in results.

The skill has `disable-model-invocation: true`. It runs only when the user names it; the running agent never picks it from the request on its own.

## Usage

```text
/experiment-plan
/experiment-plan 蒸留モデルとベースラインの比較
```

In Codex, name it with `$experiment-plan`.

## Behavior

1. Gather what is already known from the conversation and the codebase.
2. Ask, one at a time, only what the code and materials cannot answer. For each hypothesis, settle which number, compared with what, counts as support.
3. Summarize the decisions and get the user's approval. If the summary changes, ask for approval again.
4. Save the plan to `.mjun/experiments/YYYYMMDD_<slug>.md` (creating the directory if needed, using the creation date, no sequence numbers). The `Status` in the meta table starts as `planning` or `in-progress`.
5. Format with `oxfmt` (skipped if it is missing), then report the file path, purpose, and hypothesis.

Each question comes one at a time through `AskUserQuestion`, with the recommended option first and the reason for it.

Plan-writing rules:

- Do not fill in results at the planning phase: sections from `## 実験結果` onward (hypothesis verification, discussion, outlook) stay as headings only.
- `## 実装` lists implementation items only, without steps, commands, or code. Related plans, materials, and issues are linked.
- When an identifier such as `H1`, `Phase 2`, or `Exp 1` is referenced from another section, file, the meta table, or the table of contents, add a readable name (for example "H1: 弱教師強化").
- The table of contents lists only the `##` headings.

## Dependencies

- `oxfmt` (optional, for formatting)

The full procedure lives in [SKILL.md](SKILL.md).
