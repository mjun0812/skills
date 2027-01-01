---
name: ghostty-control
description: Ghosttyのwindow・tab・paneを操作し、表示を読む。Ghosttyと明示されたときと、CLAUDE.mdなどがpaneの操作先をGhosttyと定めているときだけ使う。
allowed-tools: Bash(osascript:*), Bash(sleep:*)
---

# ghostty-control

macOSのGhostty (window > tab > terminal) をAppleScriptで操作する。`<skill-dir>`は、このSKILL.mdのディレクトリを指す。

```bash
osascript "<skill-dir>/scripts/list.applescript"                       # front_app と、すべてのwindow・tab・terminalのID
osascript "<skill-dir>/scripts/read_text.applescript" <ID> 200         # scrollbackと画面の末尾200行
osascript "<skill-dir>/scripts/send_text.applescript" <ID> '<コマンド>'  # 入力してEnterを押す。入力だけなら末尾に --no-enter
```

最初に`list.applescript`を実行し、操作先を必ずID (`terminal id "<ID>"`、`tab id "<ID>" of window id "<ID>"`) で指定する。`front window`や`focused terminal`では指定しない。Ghosttyが起動していなければ、起動せずに報告して終える。

## 守ること

- 自分が作っていないterminalへ送る前に、画面を読む。別のプログラムが動いているか、promptに入力途中の文字があれば、送らずにユーザーに確認する。
- 自分が作っていないwindow・tab・terminalを閉じるときは、閉じる対象を示し、ユーザーが答えてから閉じる。「使っていないものを閉じて」のように対象の選択を任されたときも同じ。
- 強制終了、削除、push、デプロイなどのコマンドは、送る前に確認する。指定のポートが使用中なら、既存の処理を止めず、空くまで待つか別のポートを使うかをユーザーに聞く。
- フォーカス移動を頼まれた場合を除き、終了時にフォーカスを元に戻す。操作したtabで元にフォーカスのあったterminal、前面のwindowで元にフォーカスのあったterminalの順に`focus`し、最後に`tell application "<front_app>" to activate`を実行する。

## 操作

- `self=true`が自分のterminalを表す。全部が`false`なら、自分はGhosttyの外かtmuxなどの中にいる。このとき「右のpane」のような自分を基準にした指定は解決できないので、ユーザーに確認する。
- split・tab・windowは、IDを返す形で作り、cwdを指定する。

  ```bash
  osascript -e 'tell application "Ghostty"' \
    -e 'set cfg to new surface configuration' \
    -e 'set initial working directory of cfg to "/path/to/dir"' \
    -e 'get id of (split terminal id "<ID>" direction right with configuration cfg)' \
    -e 'end tell'
  # tab:    get id of focused terminal of (new tab in window id "<ID>" with configuration cfg)
  # window: get id of focused terminal of selected tab of (new window with configuration cfg)
  ```

- 隣のterminalを特定するには、`perform action "goto_split:right" on terminal id "<ID>"`が`true`を返したときだけ、`delay 0.3`の後にそのtabの`focused terminal`のIDを読む。`false`なら移動先がないので操作を中止する。
- 長いコマンドは末尾に`; echo __DONE_$?__`を付けて送り、`pid of terminal id "<ID>"`が送信前の値に戻ってから画面を1回だけ読む。`read_text.applescript`はクリップボードを一時的に使うので、短い間隔で繰り返さない。ssh先では`pid`が変わらないので、10秒以上の間隔で画面を読む。
- TUIやcoding agentの画面からは、過去の出力を読めない。必要ならファイルに書かせて読む。
- titleは`name override`で変え、空文字列で元に戻す。
- ほかの操作は、推測せずに`sdef /Applications/Ghostty.app`で調べる。

最後に、操作したterminalのIDと、コマンドの結果を報告する。
