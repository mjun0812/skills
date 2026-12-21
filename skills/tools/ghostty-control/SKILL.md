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

macOSのGhostty (window > tab > terminal)をAppleScriptで操作し、他terminalへ影響を与えずに目的の操作と結果確認を済ませる。
macOS版Ghosttyにはwindow・tab操作のCLIがないため、同梱scriptと[applescript_reference.md](references/applescript_reference.md)の実機確認済みコマンドだけを使う(`<skill-dir>`はこのSKILL.mdの絶対パス)。

## Rules

ユーザーが明示的に上書きしない限り次を守る。

1. **IDで指定する**: 操作前に`list.applescript`でIDを取得し、すべての操作で`terminal id "<ID>"` / `window id "<ID>"`を使う。`front window`・`selected tab`・`focused terminal`・`window 1`などの位置指定は使わない。
2. **依頼外に触れない**: 依頼された操作だけを行う。`close` / `close tab` / `close window`はこのセッションで自分が作成した対象に限り、それ以外を閉じる場合は事前にユーザーへ確認する。
3. **送信前の安全確認**: 削除・強制終了・push・デプロイなどの破壊的コマンドは事前にユーザーへ確認する。自分が作成したterminal以外へ送る前は`read_text.applescript`を読み、shell promptが空で待機中であることを確かめる(別プログラム実行中や入力途中なら送らず確認する)。
4. **フォーカスを戻す**: ユーザーがフォーカス移動を求めていない限り、完了後に作業開始時の前面アプリ(`front_app`)とフォーカスのあったterminalへ戻す(`split`・`goto_split`はtab内フォーカスを移し、`new window`・`new tab`・`close tab`・`focus`・`activate window`はGhosttyを前面化する)。

## Steps

1. `osascript "<skill-dir>/scripts/list.applescript"`で現在の構成と`front_app`を取得する。失敗したら続けずに原因を報告して終了する:
   - `Ghostty is not running`: 起動していない(勝手に起動しない)
   - エラー `-1743`: システム設定の「プライバシーとセキュリティ > オートメーション」でGhosttyの操作許可が必要
   - その他: Ghostty 1.4未満、または設定で`macos-applescript = false`の可能性
2. 出力(`front_app`、各terminalの`focused` / `self` / `tty` / `pid` / `cwd` / title)から対象IDを決める。
   - 全terminalが`self=false`なら自分はGhostty外またはtmux/Herdr内におり、自分基準の相対指定は解決できないため出力とユーザー確認で特定する。
   - 「隣のpane」「右のpane」などの相対指定は[隣のterminalを特定する](#隣のterminalを特定する)を使い、曖昧なら候補を提示して確認する。
3. 対象IDを明示して操作する。`split`・`new tab`・`new window`は新しいterminalのIDを返す形で実行して保持し、cwdに依存するコマンドを送る場合は`initial working directory`を指定する([作成](references/applescript_reference.md#作成))。
4. レイアウト変更は`list.applescript`、コマンド実行は待ってから`read_text.applescript`で結果を確かめる。
5. フォーカスと前面アプリを戻し、実行した操作・作成または操作したID・コマンド検証結果を報告する。

## Key Patterns

### terminalでコマンドを実行する

```bash
osascript "<skill-dir>/scripts/send_text.applescript" <ID> 'ls -la'
```

Ghosttyの`input text`はペースト相当で改行を含めても実行されないため、このscriptがテキスト送信後に`send key "enter"`を送る。入力だけで実行しない場合は末尾に`--no-enter`を付ける。

### 実行結果を読み取る

```bash
osascript "<skill-dir>/scripts/read_text.applescript" <ID> 200
```

scrollbackと現在画面の末尾行を返す(行数省略時は100行)。内部で`write_screen_file:copy`とクリップボード(退避・復元あり)を使うため、短い間隔で連呼しない。
alternate screenを使うTUIアプリやcoding agentでは現在画面しか取れないため、過去の出力が必要ならプログラムにファイルへ書かせて直接読む。

### 長時間コマンドの完了を検知する

送信前の`pid` (`list.applescript`の`pid=`。コマンド実行中は前面プロセスのPIDになり、終了するとshellのPIDに戻る)を控え、末尾にmarkerを付けて送信し、`pid`が戻るまで数秒おきに確認する。

```bash
osascript "<skill-dir>/scripts/send_text.applescript" <ID> 'make build; echo __GHOSTTY_DONE_$?__'
sleep 2
osascript -e 'tell application "Ghostty" to get pid of terminal id "<ID>"'
```

`pid`が戻ったら`read_text.applescript`を1回呼び、marker (`__GHOSTTY_DONE_0__`等)から終了コードを判定する(無ければ継続)。ssh先やネストしたshellでは`pid`が変わらないため、`read_text.applescript`を10秒以上の間隔で呼んで待つ。

### 隣のterminalを特定する

方向は`right` / `left` / `up` / `down`。フォーカス移動は非同期反映のため`delay`を省かない(出力が空ならその方向に隣は無い)。

```bash
osascript -e 'tell application "Ghostty"' \
  -e 'set moved to perform action "goto_split:right" on terminal id "<基準のID>"' \
  -e 'delay 0.3' \
  -e 'if moved then get id of focused terminal of tab id "<TAB_ID>" of window id "<WINDOW_ID>"' \
  -e 'end tell'
```

### フォーカスを戻す

`focus`はGhosttyを前面化するため、続けて`front_app` (`list.applescript`出力のアプリパス)をactivateする。前面以外のwindowで動かした場合は、先にそのtabの元terminalへ`focus`し、最後に前面windowの元terminalへ`focus`する。

```bash
osascript -e 'tell application "Ghostty" to focus terminal id "<元のID>"' \
  -e 'tell application "<front_app>" to activate'
```
