# mjun-principles

[日本語](README_ja.md)

The development workflow skills share principles for writing code and carrying out tasks. Each principle has its own file in [`principles/`](principles/). The index in [`SKILL.md`](SKILL.md) explains when to read each one.

## Usage

Read the index when the user names this skill or when starting an implementation with [`mjun-implement`](../mjun-implement/README.md). Read the full text of the principles that apply to the task and any that the procedure names.

The [`prepare_run.sh`](../mjun-implement/scripts/prepare_run.sh) script in `mjun-implement` appends the principles each reviewer, verifier, or debugger needs to that role's instructions.

## Adding and changing principles

To add a principle, create a file in `principles/` and add a link to the index with a note on when it applies. When renaming a file, update its references in the index and `prepare_run.sh`.

## Behavior

- Follow the repository's conventions and surrounding code. Use the principles when those leave a decision open.
- At the end, open the diff function by function, read each function from the top, and check it against naming and comment conventions. Even for short functions and helpers, check the whole function if even one line changed.
- When a principle changes a decision, report its name and what changed. Do not cite a principle whose full text was not read.

## Dependencies

- This skill works on its own. When using it with `mjun-implement`, install both in the same directory so the relative paths resolve.
- No CLI is required.

## Source

Based on the pstack principles from [cursor/plugins](https://github.com/cursor/plugins) (MIT License).
