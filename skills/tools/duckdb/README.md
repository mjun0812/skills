# duckdb

[日本語](README_ja.md)

Use the DuckDB CLI to check the schema of record-based data files before aggregating, inspecting, converting or joining them. Supported data includes JSONL / CSV / TSV / Parquet, JSON arrays of records, and agent session logs.

Use it to check row counts and distributions in data files. Also use it to check their keys and types, or to find duplicates and missing values. It is also for aggregating across many files and converting formats. Reach for it whenever you are about to write a Python or awk script for these tasks. It also works on files in S3, GCS, or over HTTPS, and on questions about how DuckDB behaves. Do not use it just to pull a value out of a single JSON object such as a config file or an API response (jq is enough) or to edit files.

## Usage

- "Check what keys this JSONL has and whether it has duplicates or type drift"
- "Compute the error rate per tool from the session logs"
- "Average these experiment result CSVs per model"
- "Convert this CSV to Parquet"

## Behavior

- Checks the columns and types with `DESCRIBE` before aggregating. For columns with mixed types, it looks at the breakdown with `json_type()`.
- Reads [remote files](references/remote.md) directly from S3, R2, GCS, or HTTPS.
- Never overwrites the input file. Results are written to another path.
- Before answering that DuckDB lacks a feature, or when unsure about syntax or arguments, caches DuckDB's official full-text search index locally and searches it ([references/docs-search.md](references/docs-search.md)).
- Checks the [extensions and options by format](references/formats.md) and fixes the axis order when exporting geospatial data with a coordinate system.

## Dependencies

- `duckdb` CLI 1.5 or later. Fetching the docs search index requires 2.0 or later (the cached index is readable by 1.5)
- DuckDB's `httpfs` and `fts` extensions for docs search and remote files (installed automatically on first use)

## Source

This skill combines five skills from [duckdb/duckdb-skills](https://github.com/duckdb/duckdb-skills) (MIT License) into one. They are `read-file` / `query` / `convert-file` / `duckdb-docs` / `s3-explore`. It is rewritten for agents to use in the middle of a task. The docs search procedure is based on `duckdb-docs`.

See [SKILL.md](SKILL.md) for the full procedure.
