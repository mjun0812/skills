# mjun

A development flow that takes a request from routing through a spec, implementation, and verification. Each skill can be called on its own, and `mjun-start` is the usual entry point.

## Which skill to use

| Situation                                                                | Skill                                            |
| ------------------------------------------------------------------------ | ------------------------------------------------ |
| Start any development work and let the flow pick its weight              | [`mjun-start`](mjun-start/README.md)             |
| Turn an idea or issue into a spec an implementer can start from          | [`mjun-specify`](mjun-specify/README.md)         |
| Resolve open decisions in a plan, design, or spec by answering questions | [`mjun-grilling`](mjun-grilling/README.md)       |
| Check a spec against the existing code it relies on                      | [`mjun-spec-review`](mjun-spec-review/README.md) |
| Implement an approved spec or a brief through commit and PR              | [`mjun-implement`](mjun-implement/README.md)     |
| Drive several worker agents in Herdr or Rex panes                        | [`mjun-orchestrate`](mjun-orchestrate/README.md) |
| Read the shared principles for writing code and running work             | [`mjun-principles`](mjun-principles/README.md)   |
| Turn written code conventions into local lints                           | [`mjun-rule-lint`](mjun-rule-lint/README.md)     |
| Create the procedure for launching and driving the app                   | [`mjun-verify`](mjun-verify/README.md)           |

## Shared assumptions

- The skills read each other's references, templates, and scripts by relative path. Install all nine together.
- Working documents (specs, briefs, lints, verification procedures, run logs) live under `.mjun/` in the target repository. The skills expect `.mjun/` to be ignored by a global gitignore and do not edit the repository's `.gitignore`.
- The scripts are written in zsh.
- `mjun-orchestrate` needs the `herdr` or `rex` skill and CLI, and `mjun-verify` calls the `agent-browser` skill. Both are distributed outside this repository.
