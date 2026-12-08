# Rexで動かす

SKILL.mdの手順は、Herdrのコマンドで書いてある。Rexの中で動くときは、同じ手順を、下の対応で読み替えて進める。進め方、守ること、board、報告の扱いは変わらない。ここに無いRex CLIの構文は `rex` skillに従う。

## Herdrとの違い

- **呼び名とID**: Herdrのworkspace・tab・paneは、Rexのsession・window・blockに当たる。IDは `session:…`、`window:…`、`block:…` の省略しない形で扱い、boardの `Orchestrator` と `Worker` にもその形で書く。scriptは、`Orchestrator` のpane IDが `block:` で始まるかで、Rexかどうかを見分ける
- **workerはblock IDで指す**: Rexにはagentの名前が無い。`<orch名>-<slug>` は、boardと報告での呼び名にだけ使う。コマンドには `-s <block-id> -b <block-id>` の両方を付ける。blockのIDはsessionも指すので、workerが別のsessionにいても届く
- **状態はagentの報告で分かる**: `zsh <skill-dir>/scripts/rex.sh state <block-id>` が、agentが端末へ報告した状態を返す。`idle`・`working`・`blocked`・`done` の意味はHerdrと同じである。`error` はagentが失敗して止まった状態で、`idle` と同じに扱って画面を読む。`none` はagentが動いていない(shellに戻った、またはblockが無い)ことを示し、Herdrの「`unknown` が続く、またはpaneがshellに戻っている」と同じに扱う
- **workerにできるagent種別**: 状態を端末へ報告するagentだけである。`claude`・`codex`・`opencode` は報告する。`agy` は確かめていないので、Phase 1の選択肢に出さない
- **完了の知らせは届かない**: workerのhookと通知のpluginは、Herdrのpaneへ知らせを送る。Rexでは `DONE` などのmessageが届かないので、waitが返ったら `rex.sh state` で止まったことを確かめ、報告ファイルの `Status:` で次の行動を決める(Phase 5の「`idle` / `done` なのに報告が届いていなければ」の項)
- **worktreeはgitで作る**: Rexにはworktreeを作るコマンドが無い。orchestratorが `git worktree add` で作り、そのcheckoutにsessionを1つ作る。置き場は `<repo-rootの親>/<repo名>-worktrees/<branch>` とする
- **閉じてよいもの**: 自分が作っていないblock・window・sessionは閉じない。`rex kill` は、自分がworktreeのために作ったsessionにだけ使う。`rex server` のコマンドは使わない

## コマンドの対応

`<block>` はworkerのblock ID、`<session-id>` はorchestratorのsession ID、`<skill-dir>` はSKILL.mdのあるディレクトリである。

### Phase 1

| すること                    | Rexのコマンド                                                                                                                     |
| --------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| Rexの中かを確かめる         | `test -n "${REX_BLOCK:-}"`                                                                                                        |
| 自分の位置                  | `rex block inspect "$REX_BLOCK" -s "$REX_BLOCK" --json` の `.session_id`(workspace)、`.block.window_id`(tab)。paneは `$REX_BLOCK` |
| 現在のtab label             | `rex window ls -s <session-id> --json` で、自分のwindowの `label`                                                                 |
| tab labelを変える、元に戻す | `rex window rename -s <session-id> <window-id> "<label>"`                                                                         |

### Phase 3

| すること                | Rexのコマンド                                                                                                                                                                                                     |
| ----------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| worktreeを作る          | `git -C <repo-root> worktree add -b <branch> <path> <base>`。既存のbranchをcheckoutするときは `git -C <repo-root> worktree add <path> <branch>`                                                                   |
| worktreeのsessionを作る | `rex new "<branch>" -c <path> --env MJUN_ORCH_WORKER=1 --json`。`.session_id` と `.initial_windows[0].block_ids[0]` を記録し、そのblockをworkerに使う                                                             |
| worker tabを作る        | `rex window new "<label>" -s <session-id> -c <repo-root> --focus=false --env MJUN_ORCH_WORKER=1 --json`。`.window_id` と `.block_ids[0]` を記録する                                                               |
| worker tabを分割する    | `rex split -s <同じwindowのblock> -b <同じwindowのblock> --split=right -c <repo-root> --focus=false --env MJUN_ORCH_WORKER=1 --json`。`.block_ids[0]` が新しいblockである。向きは `right` と `below` を交互に使う |
| paneの名前を変える      | `rex block rename -s <block> <block> "<label>"`                                                                                                                                                                   |

worker tabのpaneの数は、`rex block ls -s <session-id> -w <window-id> --json` で数える。

`git worktree add` が、branchが別のworktreeにcheckout済みのために失敗したら、Herdrのときと同じくkindを `tab` に変える。

### Phase 4とPhase 5

| すること                        | Rexのコマンド                                                                                                                                                                                   |
| ------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| workerを起動する                | `zsh <skill-dir>/scripts/rex.sh start <block> '<agent種別> <argv>'`(例: `'claude --dangerously-skip-permissions'`)。`ready` が出れば起動している。`not-ready` は `agent_not_ready` と同じに扱う |
| paneのshellでコマンドを実行する | `rex send -s <block> -b <block> '<コマンド>'` の後に `rex send-key -s <block> -b <block> enter`                                                                                                 |
| 画面を読む                      | `rex capture -s <block> -b <block> --trim --unwrap \| tail -n 80`                                                                                                                               |
| キーを送る                      | `rex send-key -s <block> -b <block> <キー>...`(例: `down enter`、`esc`、`ctrl+c ctrl+c`)                                                                                                        |
| dispatchする                    | `zsh <skill-dir>/scripts/dispatch.sh <run-dir> <slug> <block>`                                                                                                                                  |
| 状態を確かめる                  | `zsh <skill-dir>/scripts/rex.sh state <block>`                                                                                                                                                  |
| workerが止まるのを待つ          | `zsh <skill-dir>/scripts/rex.sh wait <block> --timeout <ms>`。`working` 以外になった状態を出力する。特定の状態を待つときは `--until <state>` を付ける                                           |
| workerに文を送る                | `zsh <skill-dir>/scripts/rex.sh prompt <block> "<text>"`。`blocked` が出たら `agent_blocked` と同じで、キーで答える                                                                             |
| 質問の自由入力に文を入れる      | `rex send -s <block> -b <block> "<回答>"` の後に `rex send-key -s <block> -b <block> enter`                                                                                                     |

contextを失ったときは、boardを読んだ後、`rex block ls -A --json` でblockが残っているかを、`rex.sh state` で各workerの状態を確かめる。

### workerの終了とPhase 6・Phase 8

| すること                             | Rexのコマンド                                                                                                                                                                         |
| ------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| shellに戻ったことを確かめる          | `zsh <skill-dir>/scripts/rex.sh wait <block> --until none --timeout 10000`                                                                                                            |
| paneを閉じる                         | `rex block close -s <block> <block>`。windowに残る最後のblockを閉じると、windowも閉じる                                                                                               |
| worktreeを片付ける                   | `git -C <repo-root> worktree remove <path>`(`--force` なし)。成功したら `rex kill <session-id>`。未commitの変更で失敗したら、`dirty_worktree_requires_force` と同じに扱ってpaneを残す |
| `!` で残したworktreeの消し方を伝える | `git -C <repo-root> worktree remove --force <path>` と `rex kill <session-id>`                                                                                                        |
