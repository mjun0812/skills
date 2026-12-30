# mjun-ui-design

[日本語](README_ja.md)

Collects the design rules and mjun's preferences for building UIs and web pages. `SKILL.md` is an index with one line per entry saying when it applies; the agent picks the entries that apply and reads their files.

The skill has `disable-model-invocation: true`. It runs only when the user names it; the running agent never picks it from the request on its own.

## Usage

- `/mjun-ui-design このCLIの紹介ページを作って`
- `/mjun-ui-design 設定画面を見やすくして`

In Codex, name it with `$mjun-ui-design`.

## Contents

| Location              | What it holds                                                                |
| --------------------- | ---------------------------------------------------------------------------- |
| `DESIGN.md`           | The monochrome design rules: color, type, spacing, components, and wording   |
| `design-preview.html` | A sample page for checking the rules in a browser                            |
| `preferences/`        | mjun's preferences, one per file: what to put on a screen and how to show it |

## Behavior

- Reads the index before working, then reads every entry that applies in full.
- When the project has its own `DESIGN.md` and the two disagree, follows the project's `DESIGN.md`.
- Reports the rules and preferences it used, together with the choices they changed.

## Changing rules and preferences

- To add a preference, create one file in `preferences/` and add one line to the index in `SKILL.md` saying when it applies.
- To change a color or size, edit both `DESIGN.md` and `design-preview.html`.

## Dependencies

None.

## Origin

The rules are based on [shadcn/ui](https://ui.shadcn.com). The icons in `design-preview.html` come from [lucide](https://lucide.dev) (ISC License) and [svgl](https://svgl.app).

The index is in [SKILL.md](SKILL.md).
