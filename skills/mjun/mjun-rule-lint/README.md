# mjun-rule-lint

[日本語](README_ja.md)

Convert coding conventions written in prose, such as in CLAUDE.md, ADRs, review comments, or conversations, into local lints that are kept out of the repository. The lints live in `.mjun/lint/` (outside Git) as ast-grep rules and scripts, so even conventions in someone else's repository or ones the team has not agreed on can be enforced on your own agent's work alone, without changing other people's development environments or CI. It is also used to fix or delete lints it has already created.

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

| Argument | Effect                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| -------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `--auto` | Optional. Added when [`mjun-implement`](../mjun-implement/README.md) has this skill run. Only the findings that `scripts/backlog.sh list <repo-root> 2` prints are targeted, and lints are created without asking the user. If the convention does not decide the exceptions, the lint is created as `warning` without guessing the range to exclude. It is `error` when the whole repository has no existing violations and `warning` otherwise. Temporary files go in the `TMPDIR` the caller specifies and are not deleted. |

## Behavior

- Lints live in `.mjun/lint/`: `sgconfig.yml`, `rules/<id>.yml` (an ast-grep rule, one rule per file), `scripts/<id>.sh` (lints that ast-grep cannot express), and `backlog.tsv` (style findings from reviews, read and written by `backlog.sh`). It assumes `.mjun/` is already excluded from Git by the global gitignore, so the repository's `.gitignore` is not changed.
- A script looks only at the files passed to it as paths relative to the repository root. It prints each violation as `<file>:<line>: <what is wrong and how to fix it>` and exits 1 when there is a violation. A script whose severity is `warning` exits 0 even when it prints violations.
- A new lint is created in this order.

  1. Collect the conventions. Read the source named in the request, or otherwise `CLAUDE.md`, `AGENTS.md`, ADRs (`docs/adr/` and `.mjun/adr/`), and the convention sections of the README. Only review findings that appeared two or more times are targeted, because turning a single finding into a lint adds lints with many exceptions.
  2. Judge each convention as full (the lint can decide every way of writing the convention covers), partial (only some ways of writing can be decided), or not possible (conventions about procedure, judgment, or process). Conventions judged not possible are not turned into lints.
  3. Choose the means. If a linter the repository already uses has a rule for the same check, create a script that enables it through command arguments without changing its config. Otherwise, use an ast-grep rule for what can be decided by the shape of the syntax, and a script for everything else. The repository's existing linter config is not changed.
  4. Write the lint. A rule carries `id`, `language`, `severity`, `message` (what is wrong and how to fix it), and `note` (the location of the source and a one-sentence summary of the convention). A script puts the same content in its leading comment. Exceptions the convention allows are excluded through the rule's `ignores` or a condition inside the script, and no suppression comments are written into the repository's code. If the convention does not decide the exceptions, the user is asked which range to exclude.
  5. Check it. Write an example with violations and an example without them into temporary files, confirm the lint detects only the former, and delete the temporary files. No tests or fixtures are kept. Then run it once over the whole repository and count the existing violations; if there are any, the user chooses between keeping `severity: error` and `warning` (report only, do not block).
  6. Update documents. The repository's documents (`CLAUDE.md`, `AGENTS.md`, the README, and Git-tracked ADRs) are not changed. A local ADR keeps the convention text and gains an `Enforced by: .mjun/lint/rules/<id>.yml` line.
  7. Report. A per-convention table shows the judgment, the lint file, the result of the check, the number of existing violations, and the chosen severity. It also lists what a partial convention does not catch, and the conventions judged not possible with the reason.
  8. When a lint was created from the accumulated findings, or it was decided not to create one, close the candidate with `scripts/backlog.sh close <repo-root> <key> <reason>`. If it is not closed, mjun-implement keeps reporting the same candidate at every completion.

- `scripts/run_local_lint.sh <repo-root> <base>` runs the lints only on files added or changed since `<base>` and on untracked files. It runs the ast-grep rules when `sgconfig.yml` exists, and each `scripts/*.sh` as `zsh <script> <file>...`, and exits 1 when there is a violation. Existing violations in files you did not touch do not stop the work, while existing violations in files you did touch are detected in those files.
- `scripts/backlog.sh` accumulates style findings from reviews with `add`, reads the kinds that appeared two or more times with `list`, and closes them with `close`. The findings are accumulated by `mjun-implement`.
- To fix an existing lint, read the rules and scripts in `.mjun/lint/` and find the target through the source in `note` or the leading comment. After fixing, check it again the same way as step 5 above. A lint whose source convention was removed or changed is fixed or deleted only after asking the user. If a local ADR's `Enforced by:` points to a deleted lint, the line is kept, and the user is asked whether to mark the ADR `deprecated`.

## Dependencies

- Skills: no skill is called through the Skill tool. The verification commands of [`mjun-implement`](../mjun-implement/README.md) and the small changes of [`mjun-start`](../mjun-start/README.md) run lints through this skill's `scripts/run_local_lint.sh`. `mjun-implement` also accumulates review findings through `scripts/backlog.sh`. Install this skill together with them to run the lints on every task.
- `ast-grep` (`sg` also works), `git`, and `zsh`
- Optional: the linter the repository already uses. When it has a rule for the same check, a script that calls it is created.

See [SKILL.md](SKILL.md) for the full procedure.
