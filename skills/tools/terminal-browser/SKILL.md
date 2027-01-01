---
name: terminal-browser
description: ターミナルのpaneに表示するブラウザ (terminal-browser) でページを見せ、操作する。そう明示されたときだけ使う。
---

# terminal-browser

開いているブラウザとタブは`terminal-browser ls`で確かめる。ページは`terminal-browser open <URLかHTMLファイルのパス> --split right`で自分のpaneの隣に開く(`--split`を付けないとブラウザが自分のpaneを占有する)。隣にブラウザがすでに開いていれば、`new-tab`でそこに足す。

タブの操作は`terminal-browser action -- <command>`で行う。`<command>`はagent-browserと同じで、`snapshot`が返す要素のref (`@e3`)を`click`や`fill`に渡す。最後の操作を終えたら`terminal-browser action done`を実行する。実行するまで、タブに操作中の表示が残る。

ほかのコマンドとoptionは `--help` で調べる。ブラウザは、頼まれない限り閉じない。
