# exhtml

[日本語](README_ja.md)

Explain a concept, mechanism, or research result as one self-contained HTML page. The page has a table of contents on the left and a glossary on the right, opens in the dark theme with a light toggle, and includes inline SVG or Mermaid figures and highlighted code. It needs no build step and opens directly in a browser.

The look is fixed by a bundled template; the agent writes only the content. It is not for standalone diagrams or slides.

## Usage

- 「HTMLで解説して」
- 「HTMLにまとめて」

## Behavior

- Writes the body in the order background, main content, related topics, and puts only terms the intended reader does not know in the glossary.
- Fills `assets/template.html`. The template part and the runtime block (theme toggle and table of contents generation) are not edited, and unused optional blocks (MathJax, Shiki, Mermaid) are removed.
- Runs `scripts/check_exhtml.py` and fixes the file until it reports `ok`. Among other things, it checks that the glossary has at most 20 entries, in order of first appearance, all linked from the body.
- Output goes to `/tmp/YYYY-MM-DD-<slug>.html`, overwriting a file with the same name. An existing exhtml page is edited in place and its `updated` date changes; the creation date and model name stay.
- On macOS it opens the file with `open`.
- Design rules: rounded corners only on chips, and no emoji, gradients, shadows, or external images. Figures use hand-drawn SVG for structure and Mermaid for branching, sequence, ER, and state diagrams.

## Dependencies

- When installed, `japanese-writing` supplies the prose style rules. exhtml defines only structure and appearance.
- `python3` runs the check script.

The full procedure lives in [SKILL.md](SKILL.md).
