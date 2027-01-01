# mjun-research

[日本語](README_ja.md)

Research public sources in English and Japanese and answer with cited evidence. Use it to get an overview of a technology or compare alternatives.

## Usage

- “Research DuckDB in depth” covers use cases, how it works, its origins, independent coverage, and alternatives.
- “Just draft a research plan for choosing between DuckDB and SQLite” (or `--dry-run`) previews the questions, search terms in both languages, and types of sources before any searches run.

## Behavior

The skill searches in both Japanese and English and links key claims to numbered references. Given only the name of a product or technology, it also reads independent articles and writes an overview.

The skill returns the findings in the response.

## Requirements

Web search and access to page content. Planning alone requires neither.

## Origin

Adapted from the research steps in [llm-wiki-template's research-to-inbox](https://github.com/mjun0812/llm-wiki-template/tree/main/.agents/skills/research-to-inbox).
