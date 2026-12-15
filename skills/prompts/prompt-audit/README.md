# prompt-audit

[日本語](README_ja.md)

An alias that calls `prompt-audit` from the `claude-api` skill bundled with Claude Code by name. Where `claude-api` is missing, it fetches the same procedure from [anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/claude-api) and runs it. You can run it as `/prompt-audit` without remembering the `/claude-api prompt-audit` form.

`prompt-audit` looks through prompt text such as CLAUDE.md, AGENTS.md, skills, and tool descriptions for instructions that no longer fit the target model, the project, or each other. It returns an audit report and a proposed diff, and applies edits only with the user's consent.

The skill has `disable-model-invocation: true`. It runs only when the user names it; the running agent never picks it from the request on its own.

## Usage

```text
/prompt-audit [<files or directories to audit>]
```

In Codex, name it with `$prompt-audit`.

## Behavior

- When the `claude-api` skill is installed, calls it as `claude-api prompt-audit <arguments>` and follows its procedure from there.
- Otherwise, saves `shared/prompt-audit.md` from anthropics/skills to a temporary directory with `curl` and follows it. Other `shared/` files the procedure refers to are fetched from the same place when needed.
- Files or directories given as arguments become the audit scope. Without them, the scope is the prompt text of the whole working directory. Files outside the working directory, such as `~/.claude/`, are in scope only when the arguments name them.
- The procedure files are large, so they are read in parts to the end, keeping the output from being cut off.

To audit only the Claude Code configuration (including `~/.claude/`), you can also use `/doctor prompt-audit`.

## Dependencies

- `claude-api` skill (optional): bundled with Claude Code. Without it, the procedure is fetched from anthropics/skills.
- `curl` and network access to GitHub: used to fetch the procedure when the `claude-api` skill is missing.
