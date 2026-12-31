# 機能ファイルの形

実装の詳細は書かず、利用者の操作、前提、実コマンド、観察できる結果だけを書く。

```markdown
# メモの検索

タイトルか本文に含まれる語でメモを探し、一致が無い場合と区別できる。

## 小機能

- `search-match`: タイトルと本文の一致を返し、メモのデータを変えない
- `search-empty`: 一致が無い語では、空の結果を返す

## 到達方法

- web UIの `Search memos` 入力欄に語を入れる
- terminalで `memo search <query>` を実行する

## 操作と結果

前提:

- 検証手順の「起動」と状態確認が通っている
- データ置き場にタイトル `Quarterly plan`、本文 `Draft budget` のメモがある

- **本文の一致**: `agent-browser --session verify fill 'input[aria-label="Search memos"]' budget` を実行する。一覧に `Quarterly plan` だけが出る
- **CLIの一致**: `memo search budget --json` を実行する。標準出力がタイトル `Quarterly plan` のobject 1件を含む配列になる
- **証明**: `agent-browser --session verify screenshot .mjun/evidence/<run>/search-budget.png` を残す。`budget` と `Quarterly plan` を含む

## 注意点

- 一覧は入力のたびに取り直すため、固定sleepではなく内容の変化を待つ
```
