# doc-sync

[日本語](README_ja.md)

Compare documentation in the repository with the actual implementation, find the parts that are factually out of date, and rewrite them. It covers Markdown files, docstrings and header comments, OpenAPI/Swagger specs, and example config files. Style and wording preferences are not treated as drift.

All detected drift is applied in one pass without asking for confirmation. With `--dry-run`, nothing is edited and only the drift and before/after previews are reported.

The skill has `disable-model-invocation: true`. It runs only when the user names it; the running agent never picks it from the request on its own.

## Usage

```text
/doc-sync
/doc-sync --dry-run
/doc-sync docs/api/
/doc-sync README.md --dry-run
```

In Codex, name it with `$doc-sync`.

## Arguments

| Argument    | Effect                                                                                   |
| ----------- | ---------------------------------------------------------------------------------------- |
| `--dry-run` | Report the drift and before/after previews without editing any file.                     |
| `<path>`    | Limit the scan to a directory or file. Defaults to the whole repository.                 |
| `language`  | Language for the rewritten passages. Defaults to the language the document already uses. |

## Behavior

- Finds target documents, checks each statement against the code (paths, names, signatures, CLI flags, config keys, versions), and lists the drift per file and section.
- Updates only what is factually wrong or missing, with the smallest edit. It does not add detail to correct statements, fix typos, or change style or structure.
- Follows the current implementation even when a commit message or spec disagrees with it, and mentions the disagreement in the report. When the implementation also contradicts the tests, it leaves the document unchanged.
- Leaves statements with no matching implementation unchanged, and lists them as skipped in the final report.
- Never rewrites plans or specs under `.mjun/`.
- Never commits.
- Files generated from the implementation (such as OpenAPI specs from zod-to-openapi) are not edited by hand, and are reported as out of date. In large repositories and monorepos, narrow the scan with `<path>`.

The full procedure lives in [SKILL.md](SKILL.md).
