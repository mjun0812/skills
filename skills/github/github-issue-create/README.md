# github-issue-create

[日本語](README_ja.md)

Check a bug report, todo, or note against the repository and official docs, then file it as one GitHub issue. Facts already established in the same conversation are used as well. The skill does not choose a solution; it records the options as open decisions.

## Usage

- 「これissueにしといて」
- 「調べてからissueにして」
- 「バグ報告を起票して」
- 「Todoを起票して」

```text
/github-issue-create language=ja
```

## Arguments

| Argument   | Effect                                                               |
| ---------- | -------------------------------------------------------------------- |
| `language` | Language of the issue title and body (`ja`, `en`). Defaults to `en`. |

## Behavior

- If an open issue covers the same problem, it stops and asks whether to create a new one anyway. Related issues are written as `Related to #N`.
- Follow the repository's `.github/ISSUE_TEMPLATE/` when applicable. Otherwise, choose the [English](references/ISSUE_TEMPLATE/) or [Japanese](references/ISSUE_TEMPLATE_JA/) template for the issue type. Omit empty sections.
- Follow the [visual guidelines](references/visuals.md) for diagrams, file trees and attachments.
- Labels are chosen only from labels that already exist in the repository.
- When a file structure change has been decided, it is shown as a tree-form diff.
- Information from private repositories is not written into issues posted to public repositories.
- The issue is created only after the user approves the title, body, and labels, shown together with any differences found from the material.
- After creation it re-reads the issue and reports the URL, title, and labels. When open decisions remain, it asks the user to settle them before implementation.

## Dependencies

- `gh` CLI (stops and points to `gh auth login` if authentication fails)
