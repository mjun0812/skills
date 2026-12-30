# flowhtml

[日本語](README_ja.md)

Reproduces an application's actual screens and visualizes screen transitions on a Figma/Miro-style infinite canvas in a single self-contained HTML file. No build step is required and the file opens directly in any browser.

The canvas chrome (pan, zoom, draggable artboards, minimap, minimizable outline and detail inspector, theme toggle) and the SVG connector engine (port distribution, long-range arches, label collision avoidance) are locked in the bundled template, so the agent only writes the app-specific screen mockups and transition data.

## Usage

- "Create a Figma/Miro-style HTML canvas showing this app's screen transitions."
- "Build an interactive screen flow grid HTML that reproduces the actual UI with arrows."

## Behavior

- Inspects the app's UI code and screenshots to inventory screens, states, and transition triggers.
- Fills in sections, screen artboard HTML, `canvas-data` JSON, and app-specific mockup CSS in `assets/template.html` without modifying `core-style` or `core-runtime`.
- Adds `data-jump` attributes on interactive UI triggers so clicking them zooms to the destination screen.
- Runs `scripts/check_flowhtml.py` and fixes any violations until it returns `ok` before reporting the file.
- Opens the generated HTML for review.

## Dependencies

- `python3`: Used to run the validation script (`scripts/check_flowhtml.py`).

See [SKILL.md](SKILL.md) for the full procedure.
