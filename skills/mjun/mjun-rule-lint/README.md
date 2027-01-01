# mjun-rule-lint

[日本語](README_ja.md)

Convert coding conventions written in prose, such as in CLAUDE.md, review comments, or conversations, into local lints that are kept out of the repository. The lints live in `.mjun/lint/` (outside Git) as ast-grep rules and scripts, so even conventions in someone else's repository or ones the team has not agreed on can be enforced on your own agent's work alone, without changing other people's development environments or CI. It is also used to fix or delete lints it has already created.

Do not use it to add lints to the repository's linter config, git hooks, or CI. [`mjun-start`](../mjun-start/README.md) handles that request as ordinary work.

## Usage

- 「規約をlintにして」
- 「何度も指摘していることを自動チェックにして」
- 「このlintを直して」

```text
/mjun-rule-lint
/mjun-rule-lint --auto
```

## Arguments

| Argument | Effect                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| -------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `--auto` | Optional. Added when [`mjun-implement`](../mjun-implement/README.md) has this skill run. Only the findings that `scripts/backlog.sh list <repo-root> 2` prints are targeted, and lints are created without asking the user. A lint is `error` when the convention states its exceptions and the whole repository has no existing violations, and `warning` otherwise. Temporary files go in the `TMPDIR` the caller specifies and are not deleted. |

## Behavior

- Lints live in `.mjun/lint/`: `sgconfig.yml`, `rules/<id>.yml` (an ast-grep rule, one rule per file), `scripts/<id>.sh` (lints that ast-grep cannot express), and `backlog.tsv` (style findings from reviews, read and written by `backlog.sh`). It assumes `.mjun/` is already excluded from Git by the global gitignore, so the repository's `.gitignore` is not changed.
- A script looks only at the files passed to it as paths relative to the repository root. It prints each violation as `<file>:<line>: <what is wrong and how to fix it>` and exits 1 when there is a violation. A script whose severity is `warning` exits 0 even when it prints violations.
- A new lint is created in this order.

  1. Collect the conventions. When the request does not specify a source, read `CLAUDE.md`, `AGENTS.md`, and the conventions section of the README. Of the review findings `mjun-implement` has accumulated, only those that appeared two or more times are targeted, because turning a single finding into a lint adds lints with many exceptions.
  2. Judge each convention as full (the lint can decide every way of writing the convention covers), partial (only some ways of writing can be decided), or not possible (conventions about procedure, judgment, or process). Conventions judged not possible are not turned into lints.
  3. If a linter the repository already uses has a rule for the same check, create a script that enables it through command arguments without changing its config. Otherwise, use an ast-grep rule for what can be decided by the shape of the syntax, and a script for everything else. The source and a summary of the convention go in the rule's `note` or the script's leading comment.
  4. Ask the user which range to exclude if the convention does not state its exceptions, and whether to keep `error` or use `warning` (report only, do not block) if there are existing violations.
  5. Confirm that only the example with violations is detected, and leave none of the files used for the check.
  6. Report a per-convention table with the judgment, the lint file, the result of the check, the number of existing violations, and the severity.
  7. When a lint was created from the accumulated findings, or it was decided not to create one, close the candidate with `scripts/backlog.sh close <repo-root> <key> <reason>`. If it is not closed, mjun-implement keeps reporting the same candidate at every completion.

- `scripts/run_local_lint.sh <repo-root> <base>` runs the lints only on files added or changed since `<base>` and on untracked files. It runs the ast-grep rules when `sgconfig.yml` exists, and each `scripts/*.sh` as `zsh <script> <file>...`, and exits 1 when there is a violation. Existing violations in files you did not touch do not stop the work, while existing violations in files you did touch are detected in those files.
- `scripts/backlog.sh` accumulates style findings from reviews with `add`, reads the kinds that appeared two or more times with `list`, and closes them with `close`. The findings are accumulated by `mjun-implement`.
- When an existing lint is brought in line with the current convention, it is fixed without asking and reported. A lint whose source convention was removed is deleted only after asking the user.

## Dependencies

- Skills: no skill is called through the Skill tool. The verification commands of [`mjun-implement`](../mjun-implement/README.md) and the small changes of [`mjun-start`](../mjun-start/README.md) run lints through this skill's `scripts/run_local_lint.sh`. `mjun-implement` also accumulates review findings through `scripts/backlog.sh`. Install this skill together with them to run the lints on every task.
- `ast-grep` (`sg` also works), `git`, and `zsh`
- Optional: the linter the repository already uses. When it has a rule for the same check, a script that calls it is created.

See [SKILL.md](SKILL.md) for the full procedure.
