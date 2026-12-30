# mjun-research

[日本語](README_ja.md)

Research public sources in English and Japanese and answer with cited evidence. Use it to get an overview of a technology or compare alternatives.

## Usage

- `mjun-research DuckDB` covers use cases, how it works, its origins, independent coverage, and alternatives.
- `mjun-research --dry-run DuckDB vs. SQLite` previews the questions, search terms in both languages, and types of sources before any searches run.

## Behavior

For each question, the skill reads primary sources and independent accounts, then checks for counterexamples and recent changes. It leads with the conclusion and supporting evidence, identifies disagreements and open questions, and links key claims to numbered references.

The skill returns the findings in the response. A calling workflow can specify the output format and handles saving files and downloading images.

## Requirements

Web search and access to page content. Planning alone requires neither.

## Origin

Adapted from the research steps in [llm-wiki-template's research-to-inbox](https://github.com/mjun0812/llm-wiki-template/tree/main/.agents/skills/research-to-inbox).
