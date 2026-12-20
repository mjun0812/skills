# 機能ファイルの形

H1と1段落の説明の後に、次の4つのH2をこの順で並べる。実装の詳細は書かず、ユーザー操作・変わりにくい手がかり・前提状態・実コマンド・観察できる結果だけを書く。

```markdown
# <機能名>

<ユーザーから見て、この機能で何ができるかを1段落で>

## 小機能

- `<短いID>`: <振る舞いを1行で>

## 到達方法

- <UI・キーボード・CLI・APIのうち該当するものをすべて1行ずつ>

## 操作と結果

前提:

- <操作前に成り立っている状態>

- **<操作名>**: <ユーザー操作> `<実行コマンド>` を実行する。<観察できる結果>
- **証明**: <証拠ファイルと取得コマンド、合格の条件>

## 注意点

- <検証を無効・不安定にする条件>
```

## 例

```markdown
# メモの検索

タイトルか本文に含まれる語でメモを探し、一致が無い場合と区別できる。

## 小機能

- `search-match`: タイトルと本文の一致を返し、メモのデータを変えない
- `search-empty`: 一致が無い語では、空の結果を返す
- `search-cli`: terminalから同じ結果を返す

## 到達方法

- web UIの `Search memos` 入力欄に語を入れる
- terminalで `memo search <query>` を実行する
- `GET /api/memos?q=<query>` を呼ぶ

## 操作と結果

前提:

- 検証手順の「起動」と状態確認が通っている
- データ置き場にタイトル `Quarterly plan`、本文 `Draft budget` のメモがある

- **本文の一致**: `agent-browser --session verify fill 'input[aria-label="Search memos"]' budget` を実行する。一覧に `Quarterly plan` だけが出る
- **一致なし**: 同じコマンドを `volcano` で実行する。一覧が空になる
- **CLIの一致**: `memo search budget --json` を実行する。終了コード0で、標準出力がタイトル `Quarterly plan` のobject 1件を含む配列になる
- **証明**: `agent-browser --session verify screenshot .mjun/evidence/<run>/search-budget.png` とCLI出力 `.mjun/evidence/<run>/search-cli.txt` を残す。どちらも `budget` と `Quarterly plan` を含む

## 注意点

- 一覧は入力のたびに取り直すため、固定sleepではなく内容の変化を待つ
- CLIの既定出力は人間向けなので、判定には `--json` を使う
```
