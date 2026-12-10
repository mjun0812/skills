# mjun-principles

[日本語](README_ja.md)

Hold the principles for writing code and running work that the mjun-* skills share, together with their index. Each principle lives in its own file under `principles/`, and `SKILL.md` is the index that gives one line per principle saying when it applies. In a skill that reads the index, the agent doing the work picks the principles that apply at that moment.

## Usage

This is not a skill you call yourself. Other mjun-* skills read it during their procedures, and it is loaded only when named explicitly.

- [`mjun-specify`](../mjun-specify/README.md): before writing the skeleton and the Acceptance Criteria tests, it reads the index, then the full text of the design principles its procedure names and of any other principle that applies. The types and signatures in the skeleton become a contract that is hard for the implementer to change later.
- [`mjun-implement`](../mjun-implement/README.md): the principles chosen for each role are appended to the end of that subagent's procedure file. When the principles were handed over as a list of separate files, subagents rarely read them. The index is not handed over.

## Behavior

- An agent that reads the index reads a principle that applies in full before using it.
- A principle that a procedure names is read whether or not it seems to apply.
- A principle that shaped a decision is listed in the report together with the choice it changed. A principle whose full text was not read is not listed.
- The principles guide decisions only where the repository's conventions and the surrounding code decide nothing. When they disagree, the conventions and the surrounding code win.

## Dependencies

- Skills: none. Other mjun-* skills read it by relative path, so it must be installed at the same level as them.
- No CLI is required.

## Source

The principles in `principles/` are based on the principles of pstack from [cursor/plugins](https://github.com/cursor/plugins) (MIT License).

See [SKILL.md](SKILL.md) for the index.
