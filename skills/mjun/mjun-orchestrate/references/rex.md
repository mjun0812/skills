# Rexで動かす

`SKILL.md`のHerdr手順をRex上で実行するときの読み替え表。進め方・守ること・board・報告の扱いは変わらない。ここに無いRex CLI構文は`rex` skillに従う。

## Herdrとの違い

- **呼び名とID**: workspace・tab・paneはRexのsession・window・blockに当たる。IDは省略しない形(`session:…`・`window:…`・`block:…`)で扱い、`Orchestrator`と`Worker`へ書く(scriptは`Orchestrator`のpane IDが`block:`で始まるかでRexを判定する)
- **workerの指定**: Rexにはagent名が無いため、`<orch名>-<slug>`はboardと報告での呼び名だけに使い、orchestrator名は常に`orch`とする。コマンドには`-s <block-id> -b <block-id>`の両方を付ける
- **worker用session**: kind `tab`・kind `worktree`・常駐workerのすべてを1つのworker用session内の1 windowへblockで並べ、boardの`Worker workspace`へそのsession IDを書く。**このsessionは表示させない**(`session.select`等で一度表示するとblockが縮小し元に戻らない)
- **label**: tabではなくblockのlabelを変える
- **状態**: `zsh <skill-dir>/scripts/rex.sh state <block-id>`を使う。`error`は`idle`扱い、`none`はHerdrの`unknown`継続・shell復帰扱い
- **worker種別**: `claude`・`codex`・`opencode`の3種類(agy不可)
- **閉じてよいもの**: 自作以外のblock・window・sessionは閉じない。`rex kill`は自作worker用sessionが空になったときだけ使い、`rex server`は使わない

## コマンドの対応

`<block>`はworkerのblock ID、`<session-id>`はorchestratorのsession ID、`<worker-session>`はworker用session ID、`<skill-dir>`はSKILL.mdのあるディレクトリ。

### Phase 1

| すること                    | Rexのコマンド                                                                                                                  |
| --------------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| Rexの中かを確かめる         | `test -n "${REX_BLOCK:-}"`                                                                                                     |
| 自分の位置                  | `rex block inspect "$REX_BLOCK" -s "$REX_BLOCK" --json`の`.session_id`(workspace)、`.block.window_id`(tab)。paneは`$REX_BLOCK` |
| 現在のtab label             | `rex window ls -s <session-id> --json`で自分のwindowの`label`                                                                  |
| tab labelに印を付ける、外す | `rex window rename -s <session-id> <window-id> "<label>"`                                                                      |

### Phase 3

`<作業dir>`はkind `tab`なら`<task-repo>`、常駐workerなら`<repo-root>`、kind `worktree`なら作成したworktreeの`<checkout_path>`、中継taskなら依頼元のcheckout。

| すること                   | Rexのコマンド                                                                                                                                                                                                                                                    |
| -------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| worker用sessionの存在確認  | `rex session ls --json`の`.sessions[].session_id`にboardの`Worker workspace` IDがあるか                                                                                                                                                                          |
| worker用sessionの作成      | `rex new -c <作業dir> --window workers --env MJUN_ORCH_WORKER=1 --json`。`.session_id`を`Worker workspace`へ書き、`.initial_windows[0].block_ids[0]`を使う。続けて`rex session rename <worker-session> "<作業中の印> workers"`で命名する                         |
| worker用sessionへblock追加 | `rex split -s <session内block> -b <session内block> --split=right -c <作業dir> --focus=false --env MJUN_ORCH_WORKER=1 --json`(向きは`right`と`below`を交互、既存blockは`rex block ls -s <worker-session> --json`の`.blocks[].block_id`)。`.block_ids[0]`が新block |
| workerのlabel変更          | `rex block rename -s <block> <block> "<label>"`                                                                                                                                                                                                                  |

### Phase 4とPhase 5

| すること                  | Rexのコマンド                                                                                                                |
| ------------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| worker起動                | `zsh <skill-dir>/scripts/launch.sh <run-dir> <slug> <worker> <block>`(`ready`で起動済み、`not-ready`は`agent_not_ready`扱い) |
| paneのshellでコマンド実行 | `rex send -s <block> -b <block> '<コマンド>'`の後に`rex send-key -s <block> -b <block> enter`                                |
| 画面を読む                | `rex capture -s <block> -b <block> --trim --unwrap \| tail -n 80`                                                            |
| キー送信                  | `rex send-key -s <block> -b <block> <キー>...`(例: `down enter`、`esc`、`ctrl+c ctrl+c`)                                     |
| dispatch                  | `zsh <skill-dir>/scripts/dispatch.sh <run-dir> <slug> <block>`                                                               |
| 状態確認                  | `zsh <skill-dir>/scripts/rex.sh state <block>`                                                                               |
| 停止時の待ち内容確認      | `zsh <skill-dir>/scripts/last.sh <run-dir> <slug>`(Rexではagentの報告文も`--- reported`として出る)                           |
| 状態変化の短時間待機      | `zsh <skill-dir>/scripts/rex.sh wait <block> --until <state>... --timeout <ms>`(`watch.sh`はRexもそのまま対応)               |
| workerへ文を送る          | `zsh <skill-dir>/scripts/rex.sh prompt <block> "<text>"`(`blocked`は`agent_blocked`扱い、キーで答える)                       |
| 質問の自由入力            | `rex send -s <block> -b <block> "<回答>"`の後に`rex send-key -s <block> -b <block> enter`                                    |

context喪失時はboardを読んだ後、`rex block ls -A --json`と`rex.sh state`で同期する。

### workerの終了とPhase 6・Phase 8

| すること             | Rexのコマンド                                                                                                                                            |
| -------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| shell復帰の確認      | `zsh <skill-dir>/scripts/rex.sh wait <block> --until none --timeout 10000`                                                                               |
| workerの場所を閉じる | `rex block close -s <block> <block>`。閉じた後に`rex block ls -s <worker-session> --json`の`.blocks`が空なら`rex kill <worker-session>`で空sessionを消す |
| worktreeを片付ける   | `SKILL.md`のPhase 6に従い、worktreeを削除できたときだけ上の「workerの場所を閉じる」を行う                                                                |
