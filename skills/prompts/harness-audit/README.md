# harness-audit

[日本語](README_ja.md)

An alias that calls `harness-audit` from the `claude-api` skill bundled with Claude Code by name. You can run it as `/harness-audit` without remembering the `/claude-api harness-audit` form.

`harness-audit` looks through an agent harness (the code around the model) for parts written for older models. It covers loop limits and stop conditions, tools and how their results are handled, context management, sub-agents, text injected into the model's context, request settings (model, effort, `max_tokens`, and so on), and what runs when a session starts or resumes. It returns an audit report and a proposed diff, and applies edits only with the user's consent. The prompt text itself is audited by [prompt-audit](../prompt-audit/README.md).

The skill has `disable-model-invocation: true`. It runs only when the user names it; the running agent never picks it from the request on its own.

## Usage

```text
/harness-audit [<files or directories to audit>]
```

In Codex, name it with `$harness-audit`.

## Behavior

- Calls the `claude-api` skill as `claude-api harness-audit <arguments>` and follows its procedure from there.
- Files or directories given as arguments become the audit scope. Without them, the scope is the whole working directory.
- Stops and says so when the `claude-api` skill is not installed.

## Dependencies

- `claude-api` skill: bundled with Claude Code. In other environments, install it from [anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/claude-api).
