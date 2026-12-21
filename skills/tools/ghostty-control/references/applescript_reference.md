# Ghostty AppleScriptリファレンス

macOS版Ghostty 1.4.0の`Ghostty.sdef`と実機確認に基づくリファレンス。
ここに無いコマンドやプロパティを推測で使わず、不明な点や別バージョンでは`sdef /Applications/Ghostty.app`で辞書を確認する。

共通事項:

- `osascript -e 'tell application "Ghostty" to <コマンド>'`で実行する(複数行は`-e`を並べる)。
- 対象指定は`terminal id "<ID>"`、`window id "<ID>"`、`tab id "<TAB_ID>" of window id "<WINDOW_ID>"`。
- 存在しないIDはエラー `-1728`で失敗する(`list.applescript`を取り直す)。
- `ghostty +new-window`と`+new-tab`はmacOSでは非対応(`not supported on this platform`)。

## オブジェクトとプロパティ

| オブジェクト | 読み取り専用                                                    | 読み書き可能    | 要素                   |
| ------------ | --------------------------------------------------------------- | --------------- | ---------------------- |
| application  | `name`, `frontmost`, `front window`, `version`                  | -               | `windows`, `terminals` |
| window       | `id`, `name`, `selected tab`                                    | -               | `tabs`, `terminals`    |
| tab          | `id`, `name`, `index` (1始まり), `selected`, `focused terminal` | `name override` | `terminals`            |
| terminal     | `id`, `name`, `working directory`, `pid`, `tty`                 | `name override` | -                      |

- `tty`は`/dev/ttys005`形式でterminal内の`tty`出力と一致する。
- `name override`はtitleの上書きで、空文字列を指定すると解除される(window titleは変更不可)。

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

`split`の方向は`right` / `left` / `down` / `up`。

surface configurationのフィールド:

| フィールド                  | 型           | 内容                                                         |
| --------------------------- | ------------ | ------------------------------------------------------------ |
| `initial working directory` | text         | 起動時のcwd                                                  |
| `command`                   | text         | shellの代わりに実行するコマンド                              |
| `initial input`             | text         | 起動後に入力するテキスト。改行を含めると、その行が実行される |
| `environment variables`     | textのリスト | `KEY=VALUE` 形式の環境変数                                   |
| `font size`                 | real         | フォントサイズ(pt)                                           |
| `wait after command`        | boolean      | コマンド終了後もterminalを開いたままにする                   |

`window-inherit-working-directory = false`の環境では分割元のcwdを引き継がないため、cwd固定時は`initial working directory`を指定する。

```bash
osascript -e 'tell application "Ghostty"' \
  -e 'set cfg to new surface configuration' \
  -e 'set initial working directory of cfg to "/path/to/dir"' \
  -e 'get id of (split terminal id "<ID>" direction right with configuration cfg)' \
  -e 'end tell'
```

新しいtab・windowの作成時は中のterminal IDを取り出して保持する:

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

`confirm-close-surface`を有効にしていると、プロセス実行中のterminalを閉じるときに確認ダイアログを表示することがある。

### 入力

| コマンド                                              | 用途                                                                      |
| ----------------------------------------------------- | ------------------------------------------------------------------------- |
| `input text "<text>" to <terminal>`                   | ペースト入力(改行を含めてもコマンド実行されない)                          |
| `send key "<key>" [modifiers "<mods>"] to <terminal>` | キー送信(`modifiers`: `shift`/`control`/`option`/`command`をカンマ区切り) |

```bash
# Ctrl+Cで実行中のコマンドを中断する
osascript -e 'tell application "Ghostty" to send key "c" modifiers "control" to terminal id "<ID>"'
```

コマンド送信には引用符のescapeが不要な`send_text.applescript`を使う。

### perform action

`perform action "<action>" on <terminal>`は実行可否を真偽値で返す(未存在actionや隣が無い`goto_split`は`false`)。

| action                        | 用途                                                                                                              |
| ----------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| `goto_split:<方向>`           | 隣のterminalへフォーカス移動(`right` / `left` / `up` / `down` / `previous` / `next`)                              |
| `resize_split:<方向>,<pixel>` | split境界を動かす(`up` / `down` / `left` / `right`)                                                               |
| `equalize_splits`             | windowのsplitを等分にする                                                                                         |
| `toggle_split_zoom`           | terminalのzoomを切り替える                                                                                        |
| `write_screen_file:copy`      | scrollback＋現在画面を一時ファイルへ書き出しパスをクリップボードへ入れる(読み取りは`read_text.applescript`を使う) |
| `write_scrollback_file:copy`  | scrollbackだけを一時ファイルへ書き出しパスをクリップボードへ入れる                                                |

## フォーカスへの影響

| 操作                                                                                            | 前面アプリ          | tab内フォーカス        |
| ----------------------------------------------------------------------------------------------- | ------------------- | ---------------------- |
| プロパティ読み取り、`name override`、`input text`、`send key`、`select tab`、`close <terminal>` | 変わらない          | 変わらない             |
| `split`、`perform action "goto_split:..."`                                                      | 変わらない          | 移動先のterminalへ移る |
| `new window`、`new tab`、`close tab`、`focus`、`activate window`                                | Ghosttyが前面になる | -                      |
