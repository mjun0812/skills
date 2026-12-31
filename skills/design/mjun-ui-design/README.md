# mjun-ui-design

[日本語](README_ja.md)

Collects the design rules and mjun's preferences for building UIs and web pages.

The skill has `disable-model-invocation: true`. It runs only when the user names it; the running agent never picks it from the request on its own.

## Usage

- `/mjun-ui-design このCLIの紹介ページを作って`
- `/mjun-ui-design 設定画面を見やすくして`

In Codex, name it with `$mjun-ui-design`.

## Contents

| Location              | What it holds                                                                            |
| --------------------- | ---------------------------------------------------------------------------------------- |
| `DESIGN.md`           | The monochrome design rules: color, type, spacing, components, and wording               |
| `design-preview.html` | A sample page for checking the rules in a browser                                        |
| `SKILL.md`            | How to use the skill, and mjun's preferences: what to put on a screen and how to show it |

## Behavior

- When asked for design options, or when changing how an existing screen looks, builds an HTML page in `.tmp/` that puts them next to the current state, and opens it.
- When the project has its own `DESIGN.md` and the two disagree, follows the project's `DESIGN.md`.
- Reports the rules and preferences it used, together with the choices they changed.

## Changing rules and preferences

- To add a preference, write it in `SKILL.md`.
- To change a color or size, edit both `DESIGN.md` and `design-preview.html`.

## Dependencies

None.

## Origin

The rules are based on [shadcn/ui](https://ui.shadcn.com). The icons in `design-preview.html` come from [lucide](https://lucide.dev) (ISC License) and [svgl](https://svgl.app).
