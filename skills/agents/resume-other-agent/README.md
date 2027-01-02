# resume-other-agent

[日本語](README_ja.md)

Take the session ID of another coding agent (Codex, Claude Code, Antigravity CLI, or opencode), find its session log, reconstruct what it was doing from the log plus the current git state, and write a handoff note so the work can continue safely. It is meant for when one agent stopped (rate limit, crash, context loss), not for a full session transplant.

The output is `.ai-handoff/resumed-session-<session_id>.md` at the root of the checkout where the agent was started, written from `references/resumed-session-template.md`. The location stays the same even when the source session worked in another worktree. The file name carries the session ID, so it never overwrites the handoff note of another session.

The skill has `disable-model-invocation: true`. It runs only when the user names it; the running agent never picks it from the request on its own.

## Usage

```text
/resume-other-agent
/resume-other-agent <session_id>
```

In Codex, name it with `$resume-other-agent`.

## Arguments

| Argument     | Effect                                                                                       |
| ------------ | -------------------------------------------------------------------------------------------- |
| `session_id` | Session to restore. When omitted, candidate sessions for the current repository are offered. |

## Behavior

- Decide the session ID. When it is not given, offer candidates through `AskUserQuestion`: recent sessions of agents other than the current one that worked in this repository (including its worktrees), newest first.
- Locate the log by session ID and read it according to that agent's reference. Each reference covers the structure of the history, how to extract the conversation, how to tell whether the session is still running, and how to list sessions ([Codex](references/codex.md), [Claude Code](references/claude-code.md), [Antigravity CLI](references/agy.md), [opencode](references/opencode.md)). If no log matches, or the session belongs to another repository, report to the user and stop.
- Check the current state with `pwd`, `git rev-parse --show-toplevel`, `git branch --show-current`, `git status --short`, `git diff --stat`, and `git log --oneline -n 20`. Also check whether the source session is still running. If it is, do not start working; ask the user whether to wait for it to finish or to stop it and take over.
- Extract from the log: the user's goal and last agreed direction, edited files, executed commands, test/lint/build results, errors and unresolved problems, and next steps. Everything is cross-checked against the current git state.
- Save the result to `.ai-handoff/resumed-session-<session_id>.md`. If a note for the same session already exists, update it without asking.
- Before continuing, it briefly states the recovered goal and the next step. The final response starts with the source agent and session ID, its state, the log file, the goal, the files that were being changed, and the confidence of the recovery.

Safety rules:

- Never output secrets, tokens, API keys, or credentials.
- Use only the log whose session ID matches; do not mix up unrelated sessions.
- Never re-run commands found in the log without verifying them.
- Never continue without checking the git state.
- Do not assert when confidence is low, and do not paste large parts of the log.

## Dependencies

- `git`, `rg`, `jq`
- Optional: `sqlite3` (Antigravity CLI and opencode histories, and the Codex session list), `lsof` (checking whether a Codex session is running), `zstd` (compressed Codex logs)

The full procedure lives in [SKILL.md](SKILL.md).
