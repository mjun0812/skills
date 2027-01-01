# wiki-eval

[日本語](README_ja.md)

Evaluate answers based on a wiki or handbook. Specify the document collection and any separate source material in the request or project instructions.

## Usage

- “Create question-answering test cases for `handbook/` only.”
- “Score answers from `wiki/` and check their claims against the original material in `sources/`.”
- “Compare answer quality before and after the revision using the same questions.”

## Behavior

The skill saves the questions and the answer key separately in a file, then collects each answer in an independent session. If you provide collected answers, it scores those instead. It evaluates retrieval, citations, synthesis across documents, and responses to insufficient evidence. It reports the reasoning and references for each verdict and excludes inapplicable or unrun cases from the totals. The documents stay unchanged.

## Requirements

Access to search and read the documents. Collecting new answers requires subagents or fresh CLI sessions that do not share history.

## Origin

Adapted from [wiki-eval in llm-wiki-template](https://github.com/mjun0812/llm-wiki-template/tree/b9c29a2178168b0e3729dffb151f17c72f3deb10/.agents/skills/wiki-eval) for use with other knowledge bases.
