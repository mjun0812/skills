---
name: terminal-browser
description: >-
  terminal-browser (ターミナルのpaneの中に描画されるブラウザ) でWebページやローカルのHTMLファイルをユーザーに見せ、開いているタブを操作するSkill。
  ユーザーが「terminal-browserで開いて」「terminal-browserのタブを操作して」のように、terminal-browserと明示して依頼したときや、
  terminal-browserで開いているタブを読む・操作するときに使うこと。
  terminal-browserと明示されていないブラウザ操作 (データの取得、テスト、自動化、ユーザーのChromeでの操作) には使わない。
---

# terminal-browser

ユーザーに見せるページは、`terminal-browser open <URLまたはHTMLファイルのパス> --split right` で自分のpaneの隣に開く。`--split` を付けないと、ブラウザが自分のpaneを占有する。

開いたタブは `terminal-browser action -- <command>` で操作する。`<command>` はagent-browserのCLIと同じで、`snapshot` が返す要素のref (`@e3`) を `click` や `fill` に渡す。最後の操作を終えたら `terminal-browser action done` を実行する。実行するまで、タブには操作中の表示が残る。

開いているブラウザとタブは `terminal-browser ls` で確かめる。各コマンドのoptionは `terminal-browser <command> --help` で調べる。

ページが自分のpaneの隣に表示され、依頼された操作の結果を報告したら完了とする。開いたブラウザは、閉じるよう依頼されない限り閉じない。
