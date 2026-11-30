# Ghostty AppleScriptリファレンス

macOS版Ghostty 1.4.0の `Ghostty.sdef` と、実機での実行結果から作成したリファレンス。
ここに無いコマンドやプロパティを推測で使わないこと。不明な場合や、実機のバージョンが上記と異なる場合は `sdef /Applications/Ghostty.app` で辞書を確認する。

共通事項を次に示す。

- コマンドは `osascript -e 'tell application "Ghostty" to <コマンド>'` の形で実行する。複数行にまたがる場合は `-e` を行ごとに並べる。
- IDは `list.applescript` の出力から取る。terminalは `terminal id "<ID>"`、windowは `window id "<ID>"` で指定する。tabはwindowを経由して `tab id "<TAB_ID>" of window id "<WINDOW_ID>"` と指定する。
- 存在しないIDを指定するとエラー番号 `-1728` で失敗する。対象が閉じられているので、`list.applescript` を取り直す。
- `ghostty` コマンドの `+new-window` と `+new-tab` は、macOSでは `not supported on this platform` で失敗する。

## オブジェクトとプロパティ

| オブジェクト | 読み取り専用                                                    | 読み書き可能    | 要素                   |
| ------------ | --------------------------------------------------------------- | --------------- | ---------------------- |
| application  | `name`, `frontmost`, `front window`, `version`                  | -               | `windows`, `terminals` |
| window       | `id`, `name`, `selected tab`                                    | -               | `tabs`, `terminals`    |
| tab          | `id`, `name`, `index` (1始まり), `selected`, `focused terminal` | `name override` | `terminals`            |
| terminal     | `id`, `name`, `working directory`, `pid`, `tty`                 | `name override` | -                      |

- `pid` は前面プロセスのPIDである。shellが待機中ならshellのPID、コマンドの実行中はそのコマンドのPIDになる。
- `tty` は `/dev/ttys005` の形式で、terminal内で `tty` コマンドを実行した結果と一致する。
- `name override` はtitleの上書きで、空文字列を設定すると解除される。windowのtitleは変更できない。

```bash
osascript -e 'tell application "Ghostty" to set name override of terminal id "<ID>" to "build"'
osascript -e 'tell application "Ghostty" to set name override of tab id "<TAB_ID>" of window id "<WINDOW_ID>" to "dev"'
```

## コマンド一覧

### 作成

| コマンド                                                       | 戻り値                |
| -------------------------------------------------------------- | --------------------- |
| `new surface configuration`                                    | surface configuration |
| `split <terminal> direction <方向> [with configuration <cfg>]` | 新しいterminal        |
| `new tab [in <window>] [with configuration <cfg>]`             | 新しいtab             |
| `new window [with configuration <cfg>]`                        | 新しいwindow          |

`split` の方向は `right` / `left` / `down` / `up` のいずれかを指定する。

surface configurationは、新しいterminalの起動条件をまとめたレコードで、次のフィールドを持つ。

| フィールド                  | 型           | 内容                                                         |
| --------------------------- | ------------ | ------------------------------------------------------------ |
| `initial working directory` | text         | 起動時のcwd                                                  |
| `command`                   | text         | shellの代わりに実行するコマンド                              |
| `initial input`             | text         | 起動後に入力するテキスト。改行を含めると、その行が実行される |
| `environment variables`     | textのリスト | `KEY=VALUE` 形式の環境変数                                   |
| `font size`                 | real         | フォントサイズ(pt)                                           |
| `wait after command`        | boolean      | コマンドの終了後もterminalを開いたままにする                 |

新しいterminalは分割元のcwdを引き継ぐとは限らない(`window-inherit-working-directory = false` の環境では引き継がない)。cwdを決めたい場合は `initial working directory` を指定する。

```bash
osascript -e 'tell application "Ghostty"' \
  -e 'set cfg to new surface configuration' \
  -e 'set initial working directory of cfg to "/path/to/dir"' \
  -e 'get id of (split terminal id "<ID>" direction right with configuration cfg)' \
  -e 'end tell'
```

新しいtabやwindowを作った場合は、その中のterminalのIDを取り出して保持する。

```bash
osascript -e 'tell application "Ghostty" to get id of focused terminal of (new tab in window id "<WINDOW_ID>")'
osascript -e 'tell application "Ghostty" to get id of focused terminal of selected tab of (new window)'
```

### フォーカスと選択

| コマンド                   | 用途                                           |
| -------------------------- | ---------------------------------------------- |
| `focus <terminal>`         | terminalへフォーカスし、そのwindowを前面に出す |
| `activate window <window>` | windowを前面に出す                             |
| `select tab <tab>`         | tabを選択する                                  |

### close

| コマンド                | 用途                            |
| ----------------------- | ------------------------------- |
| `close <terminal>`      | terminalを閉じる                |
| `close tab <tab>`       | tabと、その中のterminalを閉じる |
| `close window <window>` | windowと、その中のtabを閉じる   |

Ghosttyの設定で `confirm-close-surface` を有効にしている場合、プロセスを実行中のterminalを閉じるときに、Ghosttyは確認ダイアログを表示することがある。

### 入力

| コマンド                                              | 用途                                                                   |
| ----------------------------------------------------- | ---------------------------------------------------------------------- |
| `input text "<text>" to <terminal>`                   | テキストをペーストとして入力する。改行を含めてもコマンドは実行されない |
| `send key "<key>" [modifiers "<mods>"] to <terminal>` | キー入力を送る                                                         |

`send key` のキー名には `enter` や `q` のような名前を指定する。`modifiers` には `shift` / `control` / `option` / `command` をカンマ区切りで指定する。

```bash
# Ctrl+Cで実行中のコマンドを中断する
osascript -e 'tell application "Ghostty" to send key "c" modifiers "control" to terminal id "<ID>"'
```

コマンドの送信には、引用符のescapeが不要な `send_text.applescript` を使う。

### perform action

`perform action "<action>" on <terminal>` は、keybindに割り当てるactionを対象のterminalで実行し、実行できたかを真偽値で返す。存在しないactionや、隣のterminalが無い方向への `goto_split` では `false` を返す。

| action                        | 用途                                                                                                                |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------------- |
| `goto_split:<方向>`           | 対象のterminalから見た隣のterminalへフォーカスを移す。方向は `right` / `left` / `up` / `down` / `previous` / `next` |
| `resize_split:<方向>,<pixel>` | splitの境界を動かす。方向は `up` / `down` / `left` / `right`                                                        |
| `equalize_splits`             | windowのsplitを等分にする                                                                                           |
| `toggle_split_zoom`           | 対象のterminalのzoomを切り替える                                                                                    |
| `write_screen_file:copy`      | scrollbackと現在の画面を一時ファイルへ書き出し、そのパスをクリップボードへ入れる                                    |
| `write_scrollback_file:copy`  | 画面より上へ流れたscrollbackだけを一時ファイルへ書き出し、そのパスをクリップボードへ入れる                          |

```bash
osascript -e 'tell application "Ghostty" to perform action "toggle_split_zoom" on terminal id "<ID>"'
```

表示内容の読み取りには、クリップボードの退避と一時ファイルの削除まで含めて処理する `read_text.applescript` を使う。

## フォーカスへの影響

| 操作                                                                                                     | 前面アプリ          | tab内のフォーカス    |
| -------------------------------------------------------------------------------------------------------- | ------------------- | -------------------- |
| プロパティの読み取り、`name override` の設定、`input text`、`send key`、`select tab`、`close <terminal>` | 変わらない          | 変わらない           |
| `split`                                                                                                  | 変わらない          | 新しいterminalへ移る |
| `perform action "goto_split:..."`                                                                        | 変わらない          | 隣のterminalへ移る   |
| `new window`、`new tab`、`close tab`、`focus`、`activate window`                                         | Ghosttyが前面になる | -                    |
