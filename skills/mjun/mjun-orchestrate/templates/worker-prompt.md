# Worker Prompt

`scripts/dispatch.sh`が下のplaceholderをboardとmultiplexerの値で埋め、workerへ送る。

スクリプト結合の制約(見出し・文言を変えるときは対応scriptも直す):

- `## `見出しとその直下のcode block: `scripts/dispatch.sh`が読む
- 報告の`## Request`見出し以降: `scripts/relay.sh`が依頼文として読む
- `Write your report to {{report_path}} when you finish`: `scripts/last.sh`と通知抑制hookが会話識別に使う

## Placeholder一覧

| placeholder         | 値                                                    |
| ------------------- | ----------------------------------------------------- |
| `{{request}}`       | boardの`Request`(人間がpaneへ打つ文面)                |
| `{{location_note}}` | taskのkindに対応する下の文面                          |
| `{{memory_path}}`   | memoryの絶対パス(`<run-dir>/memory.md`)               |
| `{{slug}}`          | taskのslug                                            |
| `{{report_path}}`   | 報告ファイルの絶対パス(`<run-dir>/reports/<slug>.md`) |
| `{{checkout_path}}` | workerのcwd                                           |
| `{{branch}}`        | boardの`Branch`                                       |
| `{{base}}`          | boardの`Base`                                         |

## body

```text
{{request}}

---
{{location_note}}

Earlier workers in this run may have left notes for you in {{memory_path}}. Read it before you start if it exists. Each earlier task also has a report in the reports/ subdirectory next to memory.md, named <task>.md; if your request continues one of them, read that report too.

Write your report to {{report_path}} when you finish, and whenever you stop to wait for an answer. Create the parent directory if it is missing, and rewrite the whole file each time so it describes the current state:

    Status: <one of the values below>
    PR: <full pull request URL>      (only if you opened a pull request)
    Branch: <branch name>            (only if you committed to a branch)
    ## Result
    What you did, what you found, what is left, and what the user must decide. Start with a one-line summary.
    ## Verification
    How you checked the result: the commands you ran and what they showed, or the sources you read. Name anything you could not check, and why.
    ## Next
    One recommended next action per line, or nothing if there is none.
    ## Request
    Only with NEEDS_AGENT: the message for the other agent. Keep this the last section.

Status values:

    DONE                 Finished, and the checks in Verification passed.
    DONE_WITH_CONCERNS   Finished, but something is unchecked or doubtful. Say what in Result.
    NEEDS_CONTEXT        Stopped because you need information or a decision you cannot get yourself. Put the question in Result.
    BLOCKED              Stopped because you cannot proceed, for example a broken environment or a repeated failure. Put the cause in Result.
    NEEDS_AGENT          Stopped because your request asks for part of the work to be done by another agent (for example an independent review) and you need its result to continue. Put the message for that agent under Request, worded as it should be delivered and with absolute paths. It must not ask that agent to change files, commit, push, merge or post anything. The orchestrator hands it to another agent started in your checkout and sends you the path of that agent's report when it finishes. Later requests from you go to the same agent.

Before you finish, append a note to {{memory_path}} if you leave behind anything a later worker would need and could not learn from the repository or its git history: processes you left running and how you started them, builds, worktrees or files you created outside the repository, choices you made where the request was silent, and surprises in the environment. Keep it to a few lines, and skip it if there is nothing. Append with the command below instead of editing the file, because other workers write to it in parallel. If your work makes an earlier note untrue, say so in yours.

    cat >> {{memory_path}} <<'NOTE'

    ## {{slug}} (<date and time>)
    <your note>
    NOTE

You do not need to tell anyone when you stop. The orchestrator watches your status and reads the report file each time you stop, so write the report before you end your turn.
```

## location_note: worktree

```text
You are in a git worktree created for this task at {{checkout_path}} on branch {{branch}}. Work and commit here. Do not create another worktree and do not remove this one; the orchestrator removes it.
```

## location_note: tab

```text
Other agents are working in this repository in parallel. If you change files and neither you nor the skill you run creates a git worktree, create one and work there instead of the main checkout.
```

## location_note: stacked

`Base`がdefault branch以外のkind `worktree`で、`worktree`文面の後ろへ空白1つ挟んで連結する。

```text
This branch is stacked on {{base}}, the branch of an earlier task that is not merged yet. Treat {{base}} as the base branch: compare your changes against it, and if you open a pull request, target {{base}} instead of the default branch.
```
