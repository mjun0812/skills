# prompts

Single-shot prompts packaged as skills. Each one runs only when the user names it; the running agent never picks it from the request on its own.

## Which skill to use

| Situation                                                                                                       | Skill                                            |
| --------------------------------------------------------------------------------------------------------------- | ------------------------------------------------ |
| Find prompt text (CLAUDE.md, AGENTS.md, skills, tool descriptions) that no longer fits the model or the project | [`prompt-audit`](prompt-audit/README.md)         |
| Find agent harness code (loop, tools, context management, request settings) written for older models            | [`harness-audit`](harness-audit/README.md)       |
| Cut down the agent-facing text in a repository (AGENTS.md, skills, rules, docs)                                 | [`prune-agent-text`](prune-agent-text/README.md) |
| Cut down the tests in a codebase                                                                                | [`prune-test`](prune-test/README.md)             |
