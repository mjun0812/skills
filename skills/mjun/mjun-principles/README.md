# mjun-principles

[日本語](README_ja.md)

Hold the principles for writing code and running work that the mjun-* skills share, as short sentences in one place, `SKILL.md`.

## Usage

This is not a skill you call yourself. [`mjun-implement`](../mjun-implement/README.md) reads it during its procedure. The main conversation reads `SKILL.md` before implementing, and each subagent (`reviewer`, `verifier`, and `debugger`) receives only the principle lines chosen for its role, appended to its procedure file.

The lines are selected by their bold names, so renaming a principle also requires updating `scripts/prepare_run.sh` of `mjun-implement`.

## Behavior

- The principles guide decisions only where the repository's conventions and the surrounding code decide nothing. When they disagree, the conventions and the surrounding code win.
- A principle that changed a choice is listed in the report together with that choice.

## Dependencies

- Skills: none. `mjun-implement` reads it by relative path, so it must be installed at the same level.
- No CLI is required.

## Source

The principles are based on the principles of pstack from [cursor/plugins](https://github.com/cursor/plugins) (MIT License).
