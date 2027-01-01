---
name: github-issue-update
description: open issueをまとめて点検し、close、コメント、ラベルの更新を行う。名前で指定されたときだけ使う。
allowed-tools: Bash(gh:*), Bash(date:*), Bash(ls:*), Bash(cat:*), Bash(grep:*), Bash(rg:*), Read, Glob, Grep
disable-model-invocation: true
---

# GitHub Issue Update

open issueを点検し、ユーザーが承認した変更だけをGitHubに反映する。`gh`が未認証なら、ユーザーに`gh auth login`の実行を頼んで止まる。

引数は、コメントの言語`language` (既定は`ja`) と、反映する候補の上限`--max <N>` (既定は`100`)。上限を超えるときは、次の候補を上から順に選ぶ。

- Close: 解決済みのissue、重複したissue (古いほうを残す)、90日より長く更新が無く、コメントが0件か完了条件が抽象的なissue。`gh issue close --comment`は使わず、理由をコメントしてから閉じ、ほかの変更はしない
- ラベル変更: 既存のラベルの付け外し
- コメント追記: 関連するopen issueへの相互リンクと、本文と現在のコードとのズレ

候補を分類ごとに「`- #<番号> <タイトル> — <変更内容と理由>`」の形で一覧にし、どれを反映するかを尋ねてターンを終える。

承認を得た反映では、同一issueへの複数actionは直列に、異なるissueは5〜10件単位で実行する(secondary rate limit対策として20件超を連続投入しない)。複数行のコメントは`--body-file`で渡す。1件失敗しても残りの処理を継続し、失敗件数を集計する。

反映したら、分類ごとに反映した件数と、スキップ・上限による打ち切り・失敗の件数を報告する。
