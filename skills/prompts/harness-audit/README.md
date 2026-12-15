# harness-audit

[日本語](README_ja.md)

An alias that calls `harness-audit` from the `claude-api` skill bundled with Claude Code by name. Where `claude-api` is missing, it fetches the same procedure from [anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/claude-api) and runs it. You can run it as `/harness-audit` without remembering the `/claude-api harness-audit` form.

`harness-audit` looks through an agent harness (the code around the model) for parts written for older models. It covers loop limits and stop conditions, tools and how their results are handled, context management, sub-agents, text injected into the model's context, request settings (model, effort, `max_tokens`, and so on), and what runs when a session starts or resumes. It returns an audit report and a proposed diff, and applies edits only with the user's consent. The prompt text itself is audited by [prompt-audit](../prompt-audit/README.md).

The skill has `disable-model-invocation: true`. It runs only when the user names it; the running agent never picks it from the request on its own.

## Usage

```text
/harness-audit [<files or directories to audit>]
```

In Codex, name it with `$harness-audit`.

## Behavior

- When the `claude-api` skill is installed, calls it as `claude-api harness-audit <arguments>` and follows its procedure from there.
- Otherwise, saves `shared/harness-audit.md` from anthropics/skills to a temporary directory with `curl` and follows it. Other `shared/` files the procedure refers to are fetched from the same place when needed.
- Files or directories given as arguments become the audit scope. Without them, the scope is the whole working directory.
- The procedure files are large, so they are read in parts to the end, keeping the output from being cut off.

## Dependencies

- `claude-api` skill (optional): bundled with Claude Code. Without it, the procedure is fetched from anthropics/skills.
- `curl` and network access to GitHub: used to fetch the procedure when the `claude-api` skill is missing.
