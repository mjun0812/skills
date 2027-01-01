---
name: ghostty-control
description: Ghosttyのwindow・tab・paneを操作し、表示を読む。Ghosttyと明示されたときと、CLAUDE.mdなどがpaneの操作先をGhosttyと定めているときだけ使う。Ghosttyの設定 (config/keybind) 変更やLinux版には使わない。
allowed-tools: Bash(osascript:*), Bash(sleep:*)
---

# ghostty-control

macOSのGhostty (window > tab > terminal) をAppleScriptで操作する。`<skill-dir>`は、このSKILL.mdのディレクトリを指す。

```bash
osascript "<skill-dir>/scripts/list.applescript"                       # front_app と、すべてのwindow・tab・terminalのID
osascript "<skill-dir>/scripts/read_text.applescript" <ID> 200         # scrollbackと画面の末尾200行
osascript "<skill-dir>/scripts/send_text.applescript" <ID> '<コマンド>'  # 入力してEnterを押す。入力だけなら末尾に --no-enter
```

最初に`list.applescript`を実行し、操作先を必ずID (`terminal id "<ID>"`、`tab id "<ID>" of window id "<ID>"`)で指定する。`front window`や`focused terminal`では指定しない。失敗したら続けずに原因を報告して終える(`Ghostty is not running`なら勝手に起動しない。エラー`-1743`は「プライバシーとセキュリティ > オートメーション」の許可が必要。その他はGhostty 1.4未満または`macos-applescript = false`の可能性)。

## 守ること

- 自分が作っていないterminalへ送る前に、画面を読む。別のプログラムが動いているか、promptに入力途中の文字があれば、送らずにユーザーに確認する。
- 自分が作っていないwindow・tab・terminalを閉じるときは、閉じる対象を示し、ユーザーが答えてから閉じる。「使っていないものを閉じて」のように対象の選択を任されたときも同じ。
- 強制終了、削除、push、デプロイなどのコマンドは、送る前に確認する。指定のポートが使用中なら、既存の処理を止めず、空くまで待つか別のポートを使うかをユーザーに聞く。
- `split`・`goto_split`はtab内フォーカスを移し、`new window`・`new tab`・`close tab`・`focus`・`activate window`はGhosttyを前面化する(詳細は[AppleScriptの操作例](references/applescript_reference.md#フォーカスへの影響))。フォーカス移動を頼まれた場合を除き、終了時にフォーカスを元に戻す。

## 操作

- `self=true`が自分のterminalを表す。全部が`false`なら、自分はGhosttyの外かtmuxなどの中にいる。このとき「右のpane」のような自分を基準にした指定は解決できないので、ユーザーに確認する。
- 分割や新規作成、フォーカスの移動、名前の変更、終了の前に[AppleScriptの操作例](references/applescript_reference.md)で対象と書式を確認する。作成時はcwdを指定し、新しいterminalのIDを受け取る。
- 隣のterminalを特定するには、`goto_split`を実行して`delay 0.3`の後にそのtabの`focused terminal`のIDを読む(`false`なら移動先がないので中止する)。

  ```bash
  osascript -e 'tell application "Ghostty"' \
    -e 'set moved to perform action "goto_split:right" on terminal id "<基準のID>"' \
    -e 'delay 0.3' \
    -e 'if moved then get id of focused terminal of tab id "<TAB_ID>" of window id "<WINDOW_ID>"' \
    -e 'end tell'
  ```

- フォーカスを戻すときは、操作したtabで元にフォーカスのあったterminal、前面windowで元にフォーカスのあったterminalの順に`focus`し、最後に`front_app`をactivateする。

  ```bash
  osascript -e 'tell application "Ghostty" to focus terminal id "<元のID>"' \
    -e 'tell application "<front_app>" to activate'
  ```

- 長いコマンドは末尾に`; echo __DONE_$?__`を付けて送り、`pid of terminal id "<ID>"`が送信前の値に戻ってから画面を1回だけ読む。`read_text.applescript`はクリップボードを一時的に使うので、短い間隔で繰り返さない。ssh先では`pid`が変わらないので、10秒以上の間隔で画面を読む。
- レイアウトを変更したら、`list.applescript`で結果の構成を確かめる。
- TUIやcoding agentの画面からは、過去の出力を読めない。必要ならファイルに書かせて読む。
- ほかの操作は、推測せずに`sdef /Applications/Ghostty.app`で調べる。

最後に、操作したterminalのIDと、コマンドの結果を報告する。
