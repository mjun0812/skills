# writing-skills

[日本語](README_ja.md)

Create, edit, or review an agent skill. In every case the judgment rests on behavior observed by having subagents run the skill, not on predictions made by reading `SKILL.md`.

`SKILL.md` is only an entry point that picks one playbook from the kind of request. The procedures live in `playbooks/` and the rules for writing live in `principles/`. An agent reads the playbook for the request and the principles that playbook points at.

## Usage

- 「skillを作って」
- 「このskillを直して」
- 「このskillをレビューして」「このskillを評価して」
- Verifying a skill's behavior before deployment

## Behavior

| Request                  | Playbook              | What it does                                                                                                                                                                     |
| ------------------------ | --------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Create a new skill       | `playbooks/create.md` | Observes how an agent fails without the skill, writes only what addresses that failure, and checks that the failure is gone with the skill. Writes nothing if no failure appears |
| Edit an existing skill   | `playbooks/edit.md`   | Picks the tests from the kind of change and compares the same tests before and after the change                                                                                  |
| Review an existing skill | `playbooks/review.md` | Leaves the skill unedited and reports each problem with its evidence and a proposed fix, from five items that reading alone can settle, the trigger test, and the scenario test  |

The kind of change decides the tests. A test whose result cannot change is not run.

| Change                                                                             | Test                                         |
| ---------------------------------------------------------------------------------- | -------------------------------------------- |
| The description is written or changed                                              | Trigger test (`playbooks/trigger-test.md`)   |
| Body text that changes what an agent does is written or changed                    | Scenario test (`playbooks/scenario-test.md`) |
| The change cannot change what an agent does (typo, formatting, fixed link or path) | None                                         |

- **Trigger test**: drafts about ten scenes, half that should trigger the skill and half that are confusingly adjacent, confirms them with the user, and has five subagents, given only the list of skill names and descriptions, each answer which skill they would load. It repeats the same prompt five times with the CLI of the other client (`codex exec` from Claude Code, `claude -p` from Codex) and skips that part if the CLI is missing. A scene that matched the expected skill in three or fewer of five runs is a problem. Up to here it is a simulated selection: the names and descriptions are shown and the agent answers. When the entry of a skill (`name`, `description`, how it is called) changes, requests worded the way a user writes them are also given one at a time to a real session (`claude -p`, `codex exec`) in a sample repository, and the first skill loaded and the outcome of the request are scored separately. It starts with one run each, and only the requests that differed from the expectation or from the version before the change are run five times each.
- **Scenario test**: has subagents run the same scenario without and with the skill, inside a temporary directory, and compares the results. Steps that write externally (push, creating a PR or an issue, posting) are not run.
- For a skill under git, `scripts/description-changed.sh` decides whether the description changed.

There are six principles.

| Principle                                            | File                                     |
| ---------------------------------------------------- | ---------------------------------------- |
| Observe before writing                               | `principles/observe-before-writing.md`   |
| Write only the trigger conditions in the description | `principles/description-is-a-trigger.md` |
| Match the form to the failure                        | `principles/match-form-to-failure.md`    |
| Close the loopholes                                  | `principles/close-loopholes.md`          |
| Keep only the text that earns its place in context   | `principles/earn-context.md`             |
| Make the skill complete on its own                   | `principles/self-contained.md`           |

## Dependencies

- Subagents, used for the scenario test and the trigger test.
- Optional: `codex` and `claude`, used for the trigger test with the other client and for checking the load in a real session. That part is skipped when they are missing.
- Optional: `git`, used by `scripts/description-changed.sh` to decide whether the description changed.

The full procedure lives in [SKILL.md](SKILL.md).
