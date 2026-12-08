# mjun-specify

[日本語](README_ja.md)

Refine an idea, a GitHub issue, or a Markdown file into a specification (`spec.md` and `design.md`) that an implementer can start on without further investigation, and finalize it as spec files under `.mjun/specs/<slug>/` after human approval. The agent decides the points that research can settle and asks the human only about the points that only a human can decide. What the human reads is a one-screen decision sheet. If chosen at approval, the skill continues straight into implementation with [`mjun-implement`](../mjun-implement/README.md).

Use [`mjun-start`](../mjun-start/README.md) for a request whose kind of work still needs to be sorted out, and [`mjun-implement`](../mjun-implement/README.md) to implement an approved spec.

## Usage

- "specを作って"
- "仕様を作成して"

```text
/mjun-specify
/mjun-specify #123
/mjun-specify .mjun/specs/<slug>
/mjun-specify docs/idea.md --grill
/mjun-specify 123 --skip-trial
```

## Arguments

| Argument       | Effect                                                                                                                                                                                                                                                                                                                          |
| -------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `source`       | Optional. One of a GitHub issue number (`#123` or `123`), a GitHub URL, `.mjun/specs/<slug>`, or a Markdown path. When omitted, the conversation is used as a draft for a new spec.                                                                                                                                             |
| `--grill`      | Human-first mode. Every decision, including those the agent could settle, is decided with the human. The agent still researches the facts. Without it, the mode is Agent-first: the agent decides what it can, and only the points that only a human can decide, or that the agent is unsure about, are decided with the human. |
| `--skip-trial` | Skip the minimal implementation (trial implementation) in a temporary worktree and the skeleton.                                                                                                                                                                                                                                |

## Behavior

- The spec itself always lives in the Local spec at `.mjun/specs/<slug>/`; the GitHub issue is used only for intake and projection. The frontmatter of `spec.md` holds `status` (`active` or `done`) for the work state and `approval` (`pending` or `approved`) for the approval state. `approval: approved` is set only when the human chooses to approve. No skill refers to a `status: done` spec, and you delete it by hand.
- The output is `spec.md` and `design.md` under `.mjun/specs/<slug>/`. `skeleton.patch` is added when a skeleton is made, `research/` when external research is done, and `prototype/` when a prototype is kept.
- Human time is spent only on the points that only a human can decide and on approval through the one-screen decision sheet. Points are sorted into three kinds: Agent-owned (settled by research), Human-owned (decided by the human), and Evidence-blocked (lacking evidence).
- Where the glossary (`CONTEXT.md`) lives is decided once per repository, by asking only when it is not decided yet: Git-tracked (`CONTEXT.md` at the repo root) or local (`.mjun/CONTEXT.md`). Decisions are written under `## Decisions` in `design.md`. A spec is deleted once its work is done, so the reasons worth keeping are written by [`mjun-implement`](../mjun-implement/README.md) in the message of the commit that implements the decision.

The flow runs in this order.

1. Resolve the source and route the request: An issue number or URL is fetched with `gh`, and a closed issue stops the run. An active spec that has the same issue in `Source:` becomes the target. A request within the boundary of an existing active spec (no source, or Markdown) refines that spec without asking. A request that does not call for a spec, such as a small change, a bug fix, a refactoring that fits in one task, or a performance improvement, creates no spec and is handed to [`mjun-start`](../mjun-start/README.md) with the reason for the judgment, and the run ends. This judgment is skipped for a request that `mjun-start` handed over as a new feature.
2. Secure the Local spec: An issue and Markdown are mechanically structured into `spec.md` (the original Markdown is not modified), and without a source the spec is written from the request. Before the spec is created or updated, its frontmatter is changed to `approval: pending`. Extending an already implemented feature writes a new spec from the current code, tests, and issue, and only the increment becomes the Requirements and Acceptance Criteria.
3. Research and sort the points: Related code and the glossary are read and compared with the contract structure of `spec.md`, and gaps and vague spots become points. Wide research goes to subagents, and only a summary and `file:line` come back. If the Requirements exceed 10 items or the Modules in `design.md` are expected to reach 4 or more, a split into units that can each be an independent PR is proposed as a Human-owned decision.
4. Resolve the decisions and design: Agent-owned points are decided by self-questioning, and those with low confidence are kept as `Status: tentative`. Human-owned points are passed together, with options and research results, to [`mjun-grilling`](../mjun-grilling/README.md). Evidence-blocked points are resolved after collecting evidence and reclassifying them: primary-source research for external facts, a prototype for the real UI, state, or logic, and a minimal implementation for feasibility in the current code. Decisions are reflected under `## Decisions` in `design.md`. For a design that adds Modules or changes the signature of an existing public interface, types, signatures, and module placement are written as code in a skeleton (`skeleton.patch`) and checked with the build and type checking. Prototypes and minimal implementations run in a temporary directory or worktree and are deleted afterwards. Work never happens in the user's working tree.
5. Prepare for approval: Four steps run in this order. Tentative decisions are brought to zero by evidence or human confirmation. The self-check confirms that each AC can be judged by one command and that each Requirement has a matching AC. It also confirms that the Evidence supports its claim, that the ACs for new behavior do not already pass on the tree before the change, that `design.md` and the ACs correspond, and that the handling of existing data is written when the format of persisted data changes. `check_spec_format.sh` checks the format and that the Change Outline paths do not overlap those of other active specs. [`mjun-spec-review`](../mjun-spec-review/README.md) reviews the facts about the existing code that the spec relies on. Questions to the human end with resolving the tentative decisions, so no input is needed until the approval question. The review is skipped for a spec with one Module and no `Owner: human` decision. Only findings that hold against the explicit contract text and the facts of the code are applied, and there is no second review.
6. Present the decision sheet and get approval: What the human sees is a one-screen decision sheet that lists the purpose, what will be done, what will not be done, the handling of existing data, what the human decided, what the agent decided, examples of behavior, what to check by eye, and the remaining uncertainty. The human chooses among "apply / revise and present again / review the content as HTML / cancel", and `approval: approved` is set only for "apply". Choosing the HTML review builds an explanatory HTML page with diagrams in `/tmp` and opens it. In the same round, the human is also asked how far to take the implementation: "create a PR / commit only / merge into the base branch / do not start implementation". Without a GitHub remote, "create a PR" is not offered, and when an active spec that this one depends on exists, the question is not asked at all.
7. Project to the issue: A spec with `Source:` has the approved decision sheet and Acceptance Criteria reflected in the issue. When the issue was created by the authenticated user, they go below the original body; for another user or a bot, they go into a projection comment without rewriting the body. A spec without `Source:` gets an issue only when the user asked for one in the request or conversation, or when several people track work through issues in the repository, and the filing is delegated to [`github-issue-create`](../../github/github-issue-create/README.md). Otherwise the spec stays purely local.
8. Report the result: The path of the Local spec (with the issue number and URL when `Source:` exists), the changes, the review result, the resolved tentative decisions, and the next step are reported.
9. Hand off to implementation: When the human chose to proceed with implementation, the skill follows the report by calling `mjun-implement <spec directory> <--pr|--no-pr|--merge>` through the Skill tool without asking again. The only basis for implementation is the files under `.mjun/specs/<slug>/`. When "do not start implementation" was chosen, or the approval question was not asked, the call is not made, and a `mjun-implement` invocation that can be pasted as is is shown in one line.

## Dependencies

- Skills: [`mjun-grilling`](../mjun-grilling/README.md), [`mjun-spec-review`](../mjun-spec-review/README.md), [`mjun-start`](../mjun-start/README.md), [`mjun-implement`](../mjun-implement/README.md), [`github-issue-create`](../../github/github-issue-create/README.md)
- Optional: [`exhtml`](../../docs/exhtml/README.md). It builds the approval HTML; without it, a single self-contained HTML page is written on the spot
- `git`, `gh`, and `zsh`, plus `open` to open the approval HTML
- The skill reads `references/direct.md` of `mjun-start` and `scripts/check_spec_format.sh` of `mjun-implement` by relative path, so those two skills must be installed together with it
- `.mjun/`, where specs are placed, is assumed to be excluded from Git by the global gitignore

See [SKILL.md](SKILL.md) for the full procedure.
