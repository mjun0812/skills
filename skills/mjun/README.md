# mjun

## Development workflow

A development flow that takes a request from routing through a brief, implementation, and verification. Each skill can be called on its own, and `mjun-start` is the usual entry point.

| Situation                                                         | Skill                                            |
| ----------------------------------------------------------------- | ------------------------------------------------ |
| Start any development work and let the flow pick its weight       | [`mjun-start`](mjun-start/README.md)             |
| Resolve open decisions in a plan or design by answering questions | [`mjun-grilling`](mjun-grilling/README.md)       |
| Implement a brief or a design doc through commit and PR           | [`mjun-implement`](mjun-implement/README.md)     |
| Drive several worker agents in Herdr or Rex panes                 | [`mjun-orchestrate`](mjun-orchestrate/README.md) |
| Repeat another agent's review and fixes until nothing is left     | [`mjun-review-loop`](mjun-review-loop/README.md) |
| Read the shared principles for writing code and running work      | [`mjun-principles`](mjun-principles/README.md)   |
| Turn written code conventions into local lints                    | [`mjun-rule-lint`](mjun-rule-lint/README.md)     |

- The skills read each other's references, templates, and scripts by relative path. Install all seven together.
- Working documents (briefs, lints, verification procedures, run logs) live under `.mjun/` in the target repository. The skills expect `.mjun/` to be ignored by a global gitignore and do not edit the repository's `.gitignore`.
- The scripts are written in zsh.
- `mjun-orchestrate` needs the `herdr` or `rex` skill and CLI, `mjun-review-loop` uses either CLI to start the reviewing agent in an adjacent pane, and `mjun-implement` calls the `agent-browser` skill to operate a web app in a real browser. Both are distributed outside this repository.

## Standalone skills

Use [`mjun-research`](mjun-research/README.md) to plan an investigation, compare alternatives, or verify claims against public sources.

Use [`mjun-ui-design`](mjun-ui-design/README.md) to build or restyle a UI or web page with mjun's design rules and preferences.
