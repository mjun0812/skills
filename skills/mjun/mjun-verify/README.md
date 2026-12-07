# mjun-verify

[日本語](README_ja.md)

Create and update, under the untracked `.mjun/verify/`, a verification procedure and a feature map that let an agent start and operate a repository's app the way a user does and confirm its behavior. Even when tests pass, the app can behave differently once it actually runs, so the skill records once only the commands that really worked in that repository and the results that were really observed. An agent that opens these documents in the middle of other work does not have to rediscover how to start and operate the app. [`mjun-implement`](../mjun-implement/README.md) uses the documents to list verification commands and for the final verification by an agent that did not implement the change.

It is not for verifying an individual change itself or for adding tests. The final verification of a change is done by `mjun-implement`, using the procedure this skill wrote.

## Usage

- "このrepoの検証手順を作って"
- "アプリを動かして確かめられるようにして"
- "検証手順を更新して"

```text
/mjun-verify
/mjun-verify --auto
```

## Arguments

| Argument | Effect                                                                                                                                     |
| -------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| `--auto` | Passed when `mjun-implement` runs the skill for a repository with no verification procedure. It asks the user nothing and runs to the end. |

## Behavior

The documents live in the untracked `.mjun/verify/` with this layout.

```text
.mjun/verify/
├── README.md           # Verification procedure: start, status check, operation, evidence, cleanup, helper scripts
├── features/
│   ├── README.md       # Index of the feature map and the premises shared by all features
│   └── <feature>.md    # One file per feature
└── scripts/            # Helper scripts, called as `zsh <script>`
```

- Evidence such as screenshots and output records goes under `.mjun/evidence/<name per run>/`, never inside a temporary directory that cleanup deletes. The caller can specify the location.
- `.mjun/` is shared with worktrees through symlinks. Helper scripts do not decide the repository from their own location and treat the current directory at run time as the checkout under verification, so the same script can verify the worktree being worked on.
- The repository's `.gitignore` is not changed.

When `.mjun/verify/README.md` does not exist, the skill creates it with these steps.

1. Investigate the repository. From the code and documents, answer five points: the surface the user touches, how to start it, the means of operating it, the evidence that can be taken, and the isolation that allows running next to other instances. The user is asked only about what cannot be observed from the code, such as credentials for an external service.
2. Check that the checkout builds and starts as it is. If it does not, report the cause and stop, because a procedure written around broken code would remain as a wrong procedure.
3. Fill in every heading of [templates/verify.md](templates/verify.md) and write `.mjun/verify/README.md` with the start, status check, operation, evidence, and cleanup sections, plus helper scripts when needed.
4. Write 3 to 5 of the main user-visible features to `features/<feature>.md` in the form of [templates/feature.md](templates/feature.md). Each file has sub-features, ways to reach the feature, operations and results, and cautions, and the ways to reach it list every one of UI, keyboard, CLI, and API that applies. `features/README.md` holds the index, the premises shared by all features, and the operating conventions.
5. Run the written procedure once yourself, exactly as written. Run start, status check, operating one feature, taking evidence, and cleanup in this order, then confirm that the evidence remains after cleanup. A failed step is fixed and the run is repeated, and cleanup also runs after the failed attempt. A procedure that was never run is a draft and is not handed over as a deliverable.
   - The "operations and results" of each feature file are compared with the saved evidence one item at a time and rewritten to the observed result when they differ. A difference from the expectation is written in the feature's "cautions" as a suspected defect.
   - When an operation does not complete because the seed data lacks a premise, it is not weakened until it passes. It is reported as a failure and the reason is written in the "cautions".
   - When the proof used a stand-in for the real environment, such as a local stack, the preparation that only the stand-in performed is listed as unverified.
6. Report the files written, the features that were run through with the paths of their evidence, the features that were not run, and the app defects found. Defects are reported, not fixed.

When `.mjun/verify/README.md` already exists, the skill updates it with the following steps instead of recreating it. Only the inside of `.mjun/verify/` is edited and the app's code is not changed.

1. Compare the index in `features/README.md` with the feature files and fix gaps, leftovers, and duplicates.
2. Add the user-facing features that recent changes introduced to the feature map, after confirming where they live in the code.
3. Start the app as the procedure says and operate every feature once. After an unexpected behavior, redo the status check before operating the next feature.
4. Handle each discrepancy by sorting it into one of three kinds.
   - Document error: the described way to reach a feature or its result differs from the app. Fix the document.
   - Missing means of operation: a working behavior cannot be operated. Fix the helper script or procedure, then operate again with the fixed means to confirm.
   - App defect: behavior that should work as documented does not. Do not adjust the document; report it as a defect.
5. Report features that could not be reached with the ways tried and the missing premises (authentication, permissions, OS, external state, and so on). Add the premise to the feature map if it is not there.
6. After cleanup, confirm that the evidence remains, and report the files fixed, the features operated, the features that could not be reached, and the defects found.

With `--auto`, the behavior changes as follows.

- The user is not asked anything. Premises that cannot be observed from the code, such as credentials for an external service, are not asked about. The features that need them are reported as unreachable, and the missing premises are written in the feature file's "cautions".
- If step 2 cannot build and start the app, nothing is written; the cause is reported and the run ends.
- Temporary data is created at the location the caller specifies. Commands that create temporary data run with `TMPDIR` set to that location.
- No files or directories are deleted. Of the cleanup steps, processes are stopped, but deletion is not run and the paths to delete are reported instead. The caller deletes them.

## Dependencies

- Skill: `agent-browser` (https://github.com/vercel-labs/agent-browser). Called through the Skill tool to drive web and Electron apps by browser automation when the repository has no operating mechanism such as E2E tests.
- `git`, `zsh`, and `curl`. `zsh` runs the helper scripts, and `curl` checks HTTP services.
- Optional: `tmux`, needed when tmux or a PTY is used to run CLI and TUI apps.

See [SKILL.md](SKILL.md) for the full procedure.
