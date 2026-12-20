---
name: github-issue-update
description: open issueを横断的に点検して、closeすべきもの・内容を追記すべきもの・ラベルを追加/削除すべきものを自動判定し、最後にsummaryを提示してユーザー承認の上で一括反映するSkill。ユーザーがこのSkillを名前で指定したときだけ使うこと。
allowed-tools: Bash(gh:*), Bash(date:*), Bash(ls:*), Bash(cat:*), Bash(grep:*), Bash(rg:*), Read, Glob, Grep, AskUserQuestion
disable-model-invocation: true
---

# GitHub Issue Update

open issueを横断点検し、close・コメント追記・ラベル変更の候補を抽出して、ユーザー承認後に一括反映するSkill。

## Arguments

- `language`: コメント本文の言語(既定: `ja`)
- `--max <N>`: 1回の反映上限(既定: `100`)

## 手順

### 1. 前提情報の取得

並列で取得する(点検対象はopen issueのみ。closed issueとPRは対象外)。

- `gh auth status`(未認証なら中止)
- `gh repo view --json nameWithOwner`
- `gh label list --limit 100 --json name`
- `gh issue list --state open --limit 300 --json number,title,body,labels,createdAt,updatedAt,comments,url`
- `date -u +%Y-%m-%d`

### 2. 候補抽出と優先度付け

各open issueを次の基準で判定し、同一issueへの複数actionは束ねる(closeと他actionが重なればclose優先で理由をまとめる)。

- **close候補**
  - **解決済み**: 完了条件チェックボックスがすべて埋まっている、または参照しているファイル・コードが消失している
  - **重複**: 他open issueとタイトル正規化一致・主要キーワード3語以上一致・本文主要トークン一致(古い方を残し新しい方をclose)
  - **stale**: `updatedAt`が90日より古く、かつコメント0件または完了条件が抽象的
- **コメント追記候補**
  - 関連する別open issueとの相互リンク追記が必要
  - 本文とコードベースの現状にズレがある(参照パスの変更、一部解決済みなど)
- **ラベル変更候補**(取得した既存ラベル一覧にあるもののみ。新規ラベルは作らない)
  - **追加**: 内容に合う既存ラベルが未付与
  - **削除**: 内容と明らかに乖離するラベルが付与済み

優先度は「1. 解決済みclose → 2. 重複close → 3. stale close → 4. ラベル変更 → 5. コメント追記」とし、`--max`を超える分は低い側から打ち切って件数を控える。

### 3. Summary提示と承認

書き込み(close含む)はすべて承認後にだけ実行する。カテゴリ別(`Close` / `コメント追記` / `ラベル変更`)に「`- #<番号> <タイトル> — <理由・変更内容>`」形式で一覧を提示し、AskUserQuestionで多段に承認を取る。

1. 「すべて反映 / 個別選択 / すべてキャンセル / 詳細を見たい候補がある」
2. 「個別選択」: 4件以下はmultiSelect、5件以上は除外番号を自由入力("Other")
3. 「詳細を見たい」: 番号を聞き、コメント本文案や該当issue本文を示して再度採否を取る

### 4. 一括反映

- **同一issueの複数actionは直列**、**異なるissueは5〜10件単位で並列**実行する(GitHub secondary rate limit対策として20件超のバッチを続けて投げない)
- closeするissueには必ず理由コメントを先に投稿してからcloseする
- `gh issue close --comment`は使わない(バージョン差があるため)。複数行コメントは`--body-file <tmpfile>`を使う
- 1件失敗しても他は継続し、失敗件数を集計する

### 5. 最終レポート

カテゴリ別(Close・コメント追記・ラベル変更)の反映結果と、スキップ(却下)・打ち切り(`--max`超過)・失敗(`gh`エラー)の各件数および総候補数を報告する。
