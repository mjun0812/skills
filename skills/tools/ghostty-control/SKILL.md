---
name: ghostty-control
description: >-
  macOSのGhosttyのwindow・tab・terminal (split pane) をAppleScript (`osascript`) で操作するskill。splitの作成・フォーカス移動・リサイズ・zoom・close、
  tab/windowの作成・切替・リネーム、terminalの表示内容の読み取り、terminalへのコマンド送信と実行結果の確認を行う。
  ユーザーが「ghosttyのpaneを分割して」「ghosttyの別paneでコマンドを実行して」のように、ghosttyと明示して依頼したときに使うこと。
  CLAUDE.mdやAGENTS.mdなどの指示が、terminalを明示しないpane/tab操作の操作先をGhosttyと定めているときも、ghosttyと明示されたものとして扱う。
  どちらにも当たらないpane/tab操作の依頼 (wezterm、tmux、Herdrなど他のterminalやmultiplexerの可能性がある)、Ghostty自体の設定 (configやkeybind) の変更、Linux版Ghosttyの操作には使わない。
allowed-tools: Bash(osascript:*), Bash(sleep:*)
---

# ghostty-control

## Objective

自分が動いているterminalや依頼外のterminalに影響を与えずに目的のterminalだけを操作し、送ったコマンドの結果まで確認して報告するSkill。

Ghosttyはsplit paneの1つ1つをterminalと呼び、window > tab > terminalの構成を持つ。
macOSのGhosttyにはこれらを操作するCLIが無く(`ghostty +new-window` と `+new-tab` はmacOSでは動かない)、操作はすべてAppleScriptで行う。
weztermやtmuxの知識で代用せず、必ず同梱のscriptと [applescript_reference.md](references/applescript_reference.md) にある実機確認済みのコマンドだけを使うこと。

`<skill-dir>` は、このSKILL.mdがあるdirectoryの絶対パスに置き換える。

## Rules

ユーザーが明示的に上書きしない限り、必ず次を守ること。

1. 操作の前に必ず `osascript "<skill-dir>/scripts/list.applescript"` で現在のwindow/tab/terminal構成とIDを取得すること。
2. すべての操作で対象を `terminal id "<ID>"` または `window id "<ID>"` で指定すること。`front window`、`selected tab`、`focused terminal`、`window 1` のような位置指定は、ユーザーの操作で指す先が変わるため、意図しないterminalを操作してしまう。
3. ユーザーが依頼した操作だけを行うこと。依頼されていないterminalのclose・フォーカス移動・レイアウト変更をしない。
4. 他のterminalへ送るコマンドは非破壊なものに限ること。削除・強制終了・push・デプロイなどの破壊的コマンドを送る前はユーザーに確認する。
5. 自分が作成したterminal以外へ送信する前に、`read_text.applescript` で表示内容を読み、shellのpromptが空のまま待機していることを確かめること。editor、REPL、serverなど別のプログラムが動いている場合や、入力途中の文字がある場合は送らず、ユーザーに確認する。
6. `close` / `close tab` / `close window` の対象は、このセッションで自分が作成したものに限ること。それ以外を閉じる場合は事前にユーザーへ確認する。
7. コマンド送信後は即座に結果を判断せず、待ってから `read_text.applescript` で出力を検証すること。
8. ユーザーがフォーカス移動を求めていない限り、操作の完了後に、作業開始時の前面アプリとフォーカスのあったterminalへ戻すこと。`split` と `goto_split` は同じtab内のフォーカスを移し、`new window`・`new tab`・`close tab`・`focus`・`activate window` はGhosttyを前面アプリにする。

## Steps

0. `osascript "<skill-dir>/scripts/list.applescript"` を実行する。失敗する場合は操作を続けず、原因をユーザーに報告して終了する。
   - `Ghostty is not running`: Ghosttyが起動していない。勝手に起動しない。
   - エラー番号 `-1743`: macOSのオートメーション権限が無い。システム設定の「プライバシーとセキュリティ > オートメーション」で、実行元のアプリにGhosttyの操作を許可してもらう。
   - それ以外で操作できない場合: Ghosttyが1.4未満か、設定で `macos-applescript = false` になっている可能性を伝える。
1. 出力から対象のIDを決める。出力は1行目が作業開始時の前面アプリ(`front_app`)、以降がwindow・tab・terminalの階層で、terminalの行は `focused` (そのtabでフォーカスがあるか)、`self` (自分が動いているterminalか)、`tty`、`pid`、`cwd`、titleを持つ。
   - すべてのterminalが `self=false` なら、自分はGhosttyの外か、tmuxやHerdrなどmultiplexerの中で動いている。自分のterminalを基準とした相対指定は解決できないため、対象は出力とユーザーへの確認だけで特定する。
   - 「隣のpane」「右のpane」のような相対指定は [隣のterminalを特定する](#隣のterminalを特定する) で解決する。それ以外はユーザーの指示(「2番目のtab」など)をtitle、cwd、indexと照らし合わせる。曖昧なら候補を提示して確認する。
2. 対象IDを明示して操作する。`split`・`new tab`・`new window` は、新しいterminalのIDを返す形で実行し、後続の操作のために保持する。新しいterminalは分割元のcwdを引き継ぐとは限らないため、送るコマンドがcwdに依存する場合は `initial working directory` を指定して作る([作成](references/applescript_reference.md#作成))。
3. 操作結果を検証する。レイアウト変更は `list.applescript` で、コマンド実行は `read_text.applescript` で確認する。
4. フォーカスを戻し、実行した操作と、作成・操作したterminalやtabのIDをユーザーに報告する。

## Key Patterns

### terminalでコマンドを実行する

```bash
osascript "<skill-dir>/scripts/send_text.applescript" <ID> 'ls -la'
```

Ghosttyの `input text` はペースト相当であり、テキストに改行を含めてもコマンドは実行されない。
このscriptはテキストを送ったあとに `send key "enter"` でEnterを押す。入力するだけで実行しない場合は、末尾に `--no-enter` を付ける。

### 実行結果を読み取る

```bash
osascript "<skill-dir>/scripts/read_text.applescript" <ID> 200
```

scrollbackと現在の画面を合わせた末尾の行を返す。行数の指定を省くと100行になる。

Ghosttyには表示内容を直接返す手段が無いため、このscriptは `write_screen_file:copy` で内容を一時ファイルへ書き出させ、そのパスをクリップボード経由で受け取る。
クリップボードは退避して復元するが、呼ぶたびに一瞬書き換わるので、短い間隔で繰り返し呼ばない。

TUIアプリやcoding agentが動くterminalはalternate screenを使うことが多く、その間は現在の画面だけが返り、過去の出力は回収できない。必要な出力が取れない場合は、対象のプログラムに結果をファイルへ書かせて、そのファイルを直接読む。

### 長時間コマンドの完了を検知する

terminalの `pid` は前面プロセスのPIDで、コマンドの実行中はそのPID、終わるとshellのPIDへ戻る。
送信前の `pid` (`list.applescript` の `pid=`)を控え、コマンド末尾にmarkerを付けて送信し、`pid` が控えた値へ戻るまで数秒間隔でpollingする。

```bash
osascript "<skill-dir>/scripts/send_text.applescript" <ID> 'make build; echo __GHOSTTY_DONE_$?__'
sleep 2
osascript -e 'tell application "Ghostty" to get pid of terminal id "<ID>"'
```

`pid` が戻ったら `read_text.applescript` を1回呼び、marker (`__GHOSTTY_DONE_0__` など)から終了コードを判定する。markerが無ければ、まだ終わっていないのでpollingを続ける。

ssh先やネストしたshellの中で動くコマンドでは `pid` が変化しない。この場合は `read_text.applescript` を10秒以上の間隔で呼び、markerが現れるまで待つ。

### 隣のterminalを特定する

`goto_split` で基準のterminalからその方向へフォーカスを移し、移った先のIDを読む。方向は `right` / `left` / `up` / `down` のいずれかを指定する。

```bash
osascript -e 'tell application "Ghostty"' \
  -e 'set moved to perform action "goto_split:right" on terminal id "<基準のID>"' \
  -e 'delay 0.3' \
  -e 'if moved then get id of focused terminal of tab id "<TAB_ID>" of window id "<WINDOW_ID>"' \
  -e 'end tell'
```

出力が空なら、その方向に隣のterminalは無い。フォーカスの移動は非同期に反映されるため、`delay` を省くと移動前のIDが返る。

### フォーカスを戻す

作業開始時にフォーカスのあったterminalへ `focus` し、続けて `front_app` をactivateする。`focus` はGhosttyを前面アプリにするため、後半を省かない。`<front_app>` には `list.applescript` が出力したアプリのパス(`/Applications/Google Chrome.app/` など)をそのまま入れる。

```bash
osascript -e 'tell application "Ghostty" to focus terminal id "<元のID>"' \
  -e 'tell application "<front_app>" to activate'
```

前面のwindow以外でフォーカスを動かした場合は、先にそのtabで元のterminalへ `focus` し、最後に前面のwindowで元のterminalへ `focus` する。

## 最終チェックと返答

最後の返答前に次を確認する。

- 実行した操作がすべてユーザーの依頼に対応している
- 作成したterminalやtabのIDを報告に含めている
- コマンドを送信した場合、`read_text.applescript` による検証結果を報告に含めている
- 前面アプリとフォーカスが作業開始時の状態に戻っている(ユーザーが移動を求めた場合を除く)
