# mjun-ui-design

[日本語](README_ja.md)

Collects the design rules and mjun's preferences for building UIs and web pages.

With `disable-model-invocation: true`, the skill runs only when the user names it.

## Usage

- `/mjun-ui-design このCLIの紹介ページを作って`
- `/mjun-ui-design 設定画面を見やすくして`

In Codex, name it with `$mjun-ui-design`.

## Contents

| Location                       | What it holds                                                              |
| ------------------------------ | -------------------------------------------------------------------------- |
| `DESIGN.md`                    | The monochrome design rules: color, type, spacing, components, and wording |
| `design-preview.html`          | A sample page for checking the rules in a browser                          |
| [`SKILL.md`](SKILL.md)         | Usage and an index of when to read each preference                         |
| [`preferences/`](preferences/) | One file per preference about what to put on a screen and how to show it   |

## Behavior

- Creates badges for `README.md` with [shieldcn](https://shieldcn.dev/).
- When asked for design options, or when changing how an existing screen looks, builds an HTML page in `.tmp/` that puts them next to the current state, and opens it.
- When the project has its own `DESIGN.md` and the two disagree, follows the project's `DESIGN.md`.
- Reports the rules and preferences it used, together with the choices they changed.

## Changing rules and preferences

- To add a preference, create a file in `preferences/` and add a link to the index in `SKILL.md` with a note on when it applies.
- To change a color or size, edit both `DESIGN.md` and `design-preview.html`.

## Dependencies

None.

## Origin

The rules are based on [shadcn/ui](https://ui.shadcn.com). The icons in `design-preview.html` come from [lucide](https://lucide.dev) (ISC License) and [svgl](https://svgl.app).
