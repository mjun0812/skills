# Rexで動かす

SKILL.mdの手順は、Herdrのコマンドで書いてある。Rexの中で動くときは、同じ手順を、下の対応で読み替えて進める。進め方、守ること、board、報告の扱いは変わらない。ここに無いRex CLIの構文は `rex` skillに従う。

## Herdrとの違い

- **呼び名とID**: Herdrのworkspace・tab・paneは、Rexのsession・window・blockに当たる。IDは `session:…`、`window:…`、`block:…` の省略しない形で扱い、boardの `Orchestrator` と `Worker` にもその形で書く。scriptは、`Orchestrator` のpane IDが `block:` で始まるかで、Rexかどうかを見分ける
- **workerはblock IDで指す**: Rexにはagentの名前が無い。`<orch名>-<slug>` は、boardと報告での呼び名にだけ使う。重なっても困らないので、orchestratorの名前はいつも `orch` にする。コマンドには `-s <block-id> -b <block-id>` の両方を付ける。blockのIDはsessionも指すので、workerが別のsessionにいても届く
- **workerはworker用のsessionに置く**: worker用のworkspaceの代わりに、orchestratorごとにsessionを1つ作り、その中の1つのwindowにworkerをblockで並べる。kind `tab` と kind `worktree` のどちらのworkerも、このsessionに置く。Rexのsidebarに並ぶのはsessionとwindowなので、workerが増えても行は増えない。アプリが表示していないsessionのblockは、いくつに分割しても80桁24行のままである。boardの `Worker workspace` には、このsessionのIDを書く
- **worker用のsessionは表示させない**: アプリがこのsessionを一度表示すると、blockが分割どおりの大きさに縮み、ほかのsessionへ戻っても元の大きさに戻らない。orchestratorは `session.select` などで表示を切り替えず、ユーザーにも開くよう勧めない。workerへの回答と追加の指示は、orchestratorが受けて渡す
- **workerのlabelはblockに付ける**: tabのlabelの代わりに、workerのblockのlabelを変える
- **状態はagentの報告で分かる**: `zsh <skill-dir>/scripts/rex.sh state <block-id>` が、agentが端末へ報告した状態を返す。`idle`・`working`・`blocked`・`done` の意味はHerdrと同じである。`error` はagentが失敗して止まった状態で、`idle` と同じに扱う。`none` はagentが動いていない(shellに戻った、またはblockが無い)ことを示し、Herdrの「`unknown` が続く、またはpaneがshellに戻っている」と同じに扱う
- **workerにできるagent種別**: 状態を端末へ報告するagentだけである。`claude`・`codex`・`opencode`・`agy` は報告する
- **worktreeはgitで作る**: Rexにはworktreeを作るコマンドが無い。orchestratorが `git worktree add` で作り、worker用のsessionのblockをそのcheckoutで開く。置き場は `<repo-rootの親>/<repo名>-worktrees/<branch>` とする
- **閉じてよいもの**: 自分が作っていないblock・window・sessionは閉じない。`rex kill` は、自分が作ったworker用のsessionに、blockが残っていないときだけ使う。`rex server` のコマンドは使わない

## コマンドの対応

`<block>` はworkerのblock ID、`<session-id>` はorchestratorのsession ID、`<worker-session>` はworker用のsessionのID (boardの `Worker workspace`)、`<skill-dir>` はSKILL.mdのあるディレクトリである。

### Phase 1

| すること                    | Rexのコマンド                                                                                                                     |
| --------------------------- | --------------------------------------------------------------------------------------------------------------------------------- |
| Rexの中かを確かめる         | `test -n "${REX_BLOCK:-}"`                                                                                                        |
| 自分の位置                  | `rex block inspect "$REX_BLOCK" -s "$REX_BLOCK" --json` の `.session_id`(workspace)、`.block.window_id`(tab)。paneは `$REX_BLOCK` |
| 現在のtab label             | `rex window ls -s <session-id> --json` で、自分のwindowの `label`                                                                 |
| tab labelに印を付ける、外す | `rex window rename -s <session-id> <window-id> "<label>"`                                                                         |

### Phase 3

`<作業dir>` は、kind `tab` では `<repo-root>`、kind `worktree` では作ったworktreeのpathである。

| すること                            | Rexのコマンド                                                                                                                                                                                                                                                                                                               |
| ----------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| worktreeを作る                      | `git -C <repo-root> worktree add -b <branch> <path> <base>`。既存のbranchをcheckoutするときは `git -C <repo-root> worktree add <path> <branch>`                                                                                                                                                                             |
| worker用のsessionがあるかを確かめる | `rex session ls --json` の `.sessions[].session_id` に、boardの `Worker workspace` のIDがあるか                                                                                                                                                                                                                             |
| worker用のsessionを作る             | `rex new -c <作業dir> --window workers --env MJUN_ORCH_WORKER=1 --json`。`.session_id` をboardの `Worker workspace` に書き、`.initial_windows[0].block_ids[0]` のblockをworkerに使う。続けて `rex session rename <worker-session> "<作業中の印> workers"` で名前を付ける。`rex new` に渡した名前は、sessionの名前にならない |
| worker用のsessionにblockを足す      | `rex split -s <このsessionのblock> -b <このsessionのblock> --split=right -c <作業dir> --focus=false --env MJUN_ORCH_WORKER=1 --json`。`.block_ids[0]` が新しいblockである。向きは `right` と `below` を交互に使う。このsessionのblockは `rex block ls -s <worker-session> --json` の `.blocks[].block_id` で分かる          |
| workerのlabelを変える               | `rex block rename -s <block> <block> "<label>"`                                                                                                                                                                                                                                                                             |

`git worktree add` が、branchが別のworktreeにcheckout済みのために失敗したら、Herdrのときと同じくkindを `tab` に変える。

### Phase 4とPhase 5

| すること                               | Rexのコマンド                                                                                                                                                                                   |
| -------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| workerを起動する                       | `zsh <skill-dir>/scripts/rex.sh start <block> '<agent種別> <argv>'`(例: `'claude --dangerously-skip-permissions'`)。`ready` が出れば起動している。`not-ready` は `agent_not_ready` と同じに扱う |
| paneのshellでコマンドを実行する        | `rex send -s <block> -b <block> '<コマンド>'` の後に `rex send-key -s <block> -b <block> enter`                                                                                                 |
| 画面を読む                             | `rex capture -s <block> -b <block> --trim --unwrap \| tail -n 80`                                                                                                                               |
| キーを送る                             | `rex send-key -s <block> -b <block> <キー>...`(例: `down enter`、`esc`、`ctrl+c ctrl+c`)                                                                                                        |
| dispatchする                           | `zsh <skill-dir>/scripts/dispatch.sh <run-dir> <slug> <block>`                                                                                                                                  |
| 状態を確かめる                         | `zsh <skill-dir>/scripts/rex.sh state <block>`                                                                                                                                                  |
| 止まったworkerが何を待っているかを読む | `zsh <skill-dir>/scripts/last.sh <run-dir> <slug>`。Rexでは、agentが状態と一緒に報告した文も `--- reported` として出力する。claudeは、質問文と選択肢をこの文で報告する                          |
| 状態が変わるのを短く待つ               | `zsh <skill-dir>/scripts/rex.sh wait <block> --until <state>... --timeout <ms>`。待った状態を出力する。workerが止まるのを待つ `watch.sh` は、Rexの状態もそのまま読むので、Herdrと同じに使う     |
| workerに文を送る                       | `zsh <skill-dir>/scripts/rex.sh prompt <block> "<text>"`。`blocked` が出たら `agent_blocked` と同じで、キーで答える                                                                             |
| 質問の自由入力に文を入れる             | `rex send -s <block> -b <block> "<回答>"` の後に `rex send-key -s <block> -b <block> enter`                                                                                                     |

contextを失ったときは、boardを読んだ後、`rex block ls -A --json` でblockが残っているかを、`rex.sh state` で各workerの状態を確かめる。

### workerの終了とPhase 6・Phase 8

| すること                                           | Rexのコマンド                                                                                                                                                                                                     |
| -------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| shellに戻ったことを確かめる                        | `zsh <skill-dir>/scripts/rex.sh wait <block> --until none --timeout 10000`                                                                                                                                        |
| workerの場所を閉じる                               | `rex block close -s <block> <block>`。閉じた後に `rex block ls -s <worker-session> --json` の `.blocks` が空なら、`rex kill <worker-session>` でworker用のsessionを消す。空のsessionは、最後のblockを閉じても残る |
| worktreeを片付ける                                 | `git -C <repo-root> worktree remove <path>`(`--force` なし)。成功したら、上の「workerの場所を閉じる」を行う。未commitの変更で失敗したら、`dirty_worktree_requires_force` と同じに扱ってblockを残す                |
| 判断待ちの印を付けて残したworktreeの消し方を伝える | `git -C <repo-root> worktree remove --force <path>` と `rex block close -s <block> <block>`                                                                                                                       |
