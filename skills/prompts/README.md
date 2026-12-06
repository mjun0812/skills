# prompts

Single-shot prompts packaged as skills. Each one runs only when the user names it; the running agent never picks it from the request on its own.

## Which skill to use

| Situation                                                                       | Skill                                            |
| ------------------------------------------------------------------------------- | ------------------------------------------------ |
| Cut down the agent-facing text in a repository (AGENTS.md, skills, rules, docs) | [`agent-text-prune`](agent-text-prune/README.md) |
| Cut down the tests in a codebase                                                | [`test-prune`](test-prune/README.md)             |
