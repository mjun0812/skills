# writing-skills

[日本語](README_ja.md)

Create or edit an agent skill test-first, and review an existing one. To create or edit, run a pressure scenario with a subagent before the skill exists and record how it fails, write the skill against those failures, then rerun until the subagent complies and close the loopholes it found. It applies the red-green-refactor cycle of test-driven development to skill documents.

To review, leave the skill unedited, run the same scenario without and with the skill, and report each problem with its evidence and a proposed fix.

## Usage

- 「skillを作って」
- 「このskillを直して」
- 「このskillをレビューして」「このskillを評価して」
- Verifying a skill's behavior before deployment

## Behavior

- Defines test cases as pressure scenarios run by subagents, observes the baseline failure without the skill, writes the minimum skill that addresses those failures, and verifies compliance.
- Refactors by finding new excuses the agent uses, closing them, and re-verifying.
- When the description is written or changed, runs the trigger test to check that the description selects the skill ([references/trigger-test.md](references/trigger-test.md)). For a skill under git, `scripts/description-changed.sh` decides whether the description changed.
- Covers skill types (technique, pattern, reference), directory layout, `SKILL.md` structure, and description optimization for discovery.
- Personal skills go in the skills directory of the runtime (`~/.claude/skills/` for Claude Code).
- The test-driven development background it requires is bundled in `references/test-driven-development.md`, so it is read only from this skill and is not triggered on its own for regular implementation work.
- Other bundled references: `anthropic-best-practices.md`, `testing-skills-with-subagents.md`, `persuasion-principles.md`, and `CLAUDE_MD_TESTING.md`.

### Review

- The targets are the skill directories or `SKILL.md` files named in the request. Several can be given. The review edits neither the target skill nor any other file.
- Checks the items that reading alone can settle: the frontmatter, whether referenced files exist, whether the skill is complete within its own directory, the completion condition and the scope of side effects, and the line count of the body. Any other point counts as a problem only when a run shows an agent failing because of it.
- Runs a trigger test to check that the description selects the skill. It drafts about ten scenes, half that should trigger the skill and half that are confusingly adjacent, confirms them with the user, and has five subagents, given only the list of skill names and descriptions, each answer which skill they would load. It repeats the same prompt five times with the CLI of the other client (`codex exec` from Claude Code, `claude -p` from Codex) and skips that part if the CLI is missing. A scene that matched the expected skill in three or fewer of five runs is reported as a problem ([references/trigger-test.md](references/trigger-test.md)).
- Has subagents run the same scenario without and with the skill, inside a temporary directory, and compares whether the agents comply. Steps that write externally (push, creating a PR or an issue, posting) are not run.
- The output is a report per skill with the table of run results, the trigger test results, and the evidence and a proposed fix for each problem ([references/reviewing-skills.md](references/reviewing-skills.md)).

## Dependencies

- Subagents, used to run the baseline and compliance scenarios and the trigger test.
- Optional: `codex` and `claude`, used for the trigger test with the other client. That part is skipped when they are missing.
- Optional: `git`, used by `scripts/description-changed.sh` to decide whether the description changed.
- Optional: `scripts/render-graphs.js` renders the `dot` diagrams in a `SKILL.md` to SVG and requires Node.js and Graphviz (`dot`).

Adapted from the `writing-skills` skill in obra/superpowers v6.4.2 (MIT License, see [LICENSE](LICENSE)).

The full procedure lives in [SKILL.md](SKILL.md).
