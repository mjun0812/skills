---
name: ghostty-control
description: macOSのGhosttyのpane・tab・windowを操作し、表示の読み取りやコマンド実行を行うSkill。「Ghosttyのpaneを分割して」のように操作先を明示された場合や、AGENTS.mdやCLAUDE.mdが省略時の操作先にGhosttyを指定した場合に使う。ほかの端末、操作先が不明な依頼、設定変更、Linux版Ghosttyには使わない。
allowed-tools: Bash(osascript:*), Bash(sleep:*)
---

# ghostty-control

Ghosttyのpaneはterminalを指す。操作は同梱のscriptと[確認済みのAppleScript](references/applescript_reference.md)だけを使う。`<skill-dir>`はこのSKILL.mdがあるディレクトリの絶対パス。

## 手順

ユーザーが明示的に指定した操作だけを行う。

0. `osascript "<skill-dir>/scripts/list.applescript"` を実行する。失敗する場合は操作を続けず、原因をユーザーに報告して終了する。
   - `Ghostty is not running`: Ghosttyが起動していない。勝手に起動しない。
   - エラー番号 `-1743`: macOSのオートメーション権限が無い。システム設定の「プライバシーとセキュリティ > オートメーション」で、実行元のアプリにGhosttyの操作を許可してもらう。
   - それ以外で操作できない場合: Ghosttyが1.4未満か、設定で `macos-applescript = false` になっている可能性を伝える。
1. 出力から対象のIDを決める。出力は1行目が作業開始時の前面アプリ(`front_app`)、以降がwindow・tab・terminalの階層で、terminalの行は `focused` (そのtabでフォーカスがあるか)、`self` (自分が動いているterminalか)、`tty`、`pid`、`cwd`、titleを持つ。
   - すべてのterminalが `self=false` なら、自分はGhosttyの外か、tmuxやHerdrなどmultiplexerの中で動いている。自分のterminalを基準とした相対指定は解決できないため、対象は出力とユーザーへの確認だけで特定する。
   - 「隣のpane」「右のpane」のような相対指定は [隣のterminalを特定する](#隣のterminalを特定する) で解決する。それ以外はユーザーの指示(「2番目のtab」など)をtitle、cwd、indexと照らし合わせる。曖昧なら候補を提示して確認する。
2. `terminal id "<ID>"`や`window id "<ID>"`で対象を固定する。`front window`、`selected tab`、`focused terminal`、番号で操作しない。
   - `split`・`new tab`・`new window`では新しいterminalのIDを取得・保持する。cwdに依存する場合は[作成時](references/applescript_reference.md#作成)に`initial working directory`を指定する。
   - このセッションで自分が作っていないterminalへ送信する前は、`read_text.applescript`で空のshell promptを確認する。入力途中や別プログラムの実行中なら送信せず確認する。
   - 削除・強制終了・push・デプロイなどの破壊的コマンドの送信や、このセッションで自分が作っていないterminal・tab・windowを閉じる前はユーザーに確認する。
3. レイアウトは`list.applescript`で、送信結果は待ってから`read_text.applescript`で確認する。
4. 移動を求められた場合を除き、[開始時のフォーカスと前面アプリを復元する](#フォーカスを戻す)。操作内容、作成・操作したID、検証結果を報告する。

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

読み取り時にクリップボードを一瞬書き換えて復元するので、頻繁に呼ばない。TUIのalternate screenでは現在の画面だけが返る。過去の出力が必要なら対象プログラムにファイル出力させて読む。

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
