# ghostty-control

[English](README.md)

macOSのGhosttyのwindow・tab・terminal(split pane)をAppleScript(`osascript`)で操作する。splitの作成・フォーカス移動・リサイズ・zoom・close、tab/windowの作成・切替・リネーム、terminalの表示内容の読み取り、terminalへのコマンド送信と実行結果の確認ができる。

ghosttyと明示して依頼したときに使う。`CLAUDE.md`や`AGENTS.md`などの指示が、terminalを明示しないpane/tab操作の操作先をGhosttyと定めているときにも使う。どちらにも当たらないpane/tab操作の依頼、weztermやtmux、Herdrの操作、Ghostty自体の設定(configやkeybind)の変更、Linux版Ghosttyの操作には使わない。

## 使い方

- 「ghosttyのpaneを分割して」
- 「ghosttyの別paneでコマンドを実行して」

```text
ghosttyのpaneを右に分割して
ghosttyの隣のpaneで make build を実行して
```

## 動作

- 毎回、最初に `scripts/list.applescript` でwindow・tab・terminalの構成とIDを取得する。失敗する場合(Ghosttyが起動していない、macOSのオートメーション権限が無い、`macos-applescript = false` になっている)は、その旨を報告して終了する。
- すべての操作で対象を `terminal id` または `window id` で指定する。`front window` や `focused terminal` のような位置指定は、ユーザーの操作で指す先が変わるため使わない。「隣のpane」のような相対指定は `goto_split` で解決する。
- 依頼された操作だけを行う。依頼されていないterminalのclose、フォーカス移動、レイアウト変更はしない。
- 他のterminalへ確認なしで送るのは非破壊なコマンドのみ。削除・強制終了・push・デプロイなどは事前に確認する。`close` の対象は、そのセッションで作成したterminalやtabに限り、それ以外は確認を取る。
- 自分が作成したterminal以外へ送信する前に、表示内容を読んでshellのpromptが空のまま待機していることを確かめる。別のプログラムが動いている場合や入力途中の文字がある場合は、送らずに確認する。
- `split` と `goto_split` は同じtab内のフォーカスを移し、`new window`・`new tab`・`close tab`・`focus`・`activate window` はGhosttyを前面アプリにする。移動を求められていない限り、完了後に元の前面アプリとterminalへフォーカスを戻す。
- コマンドは `scripts/send_text.applescript` で送る。Ghosttyの `input text` はペースト相当で、テキスト中の改行ではコマンドが実行されないため、scriptがテキストのあとにEnterを送る。
- 結果は `scripts/read_text.applescript` で読み取る。Ghosttyには表示内容を直接返す手段が無いため、scriptは内容を一時ファイルへ書き出させ、そのパスをクリップボード経由で受け取る。クリップボードは退避して復元する。alternate screenを使うプログラム(TUI、coding agent)では現在の画面だけが返るため、過去の出力が必要なら、そのプログラムにファイルへ書かせて読む。
- 長時間コマンドの完了は、terminalの `pid`(前面プロセスのPID)がshellのPIDへ戻ることで検知し、末尾に付けたmarker(例: `__GHOSTTY_DONE_0__`)から終了コードを判定する。
- 最終報告には、実行した操作、作成・操作したterminalやtabのID、コマンド送信時は読み取りによる検証結果を含める。

## 依存

- macOS版Ghostty 1.4以降(実機確認済みのコマンドは[references/applescript_reference.md](references/applescript_reference.md)にある)
- `osascript`(macOS標準)
- 実行元のアプリに対する、Ghosttyを操作するオートメーション権限

手順の詳細は[SKILL.md](SKILL.md)を参照。
