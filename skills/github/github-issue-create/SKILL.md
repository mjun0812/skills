---
name: github-issue-create
description: バグ報告やメモの内容を確かめて、GitHub Issueを起票する。
allowed-tools: Bash(gh:*), Bash(git log:*), Bash(git blame:*), Bash(ls:*), Read, Write, Glob, Grep, WebSearch, WebFetch
---

# GitHub Issueの起票

依頼と会話の内容を、コードと公式資料で確かめてから、Issueを1件作る。解決策は選ばず、未決事項として並べる。

- `gh`の認証に失敗したら、`gh auth login`の実行を頼んで止まる。
- 同じ問題のopen Issueがあれば、作らずにそれを示し、新しく作るか、やめるかを尋ねる。
- タイトル・本文・labelの案と、素材と違っていた点を見せ、承認を得てから作る。
- 作成後に`gh issue view`で本文を確かめ、URL・タイトル・labelを報告する。未決事項があれば、実装前に決めるよう促す。
- public repositoryのIssueとweb検索に、private repositoryの名前・URL・固有の情報を書かない。

## 書き方

- タイトルと本文は、引数`language` (`ja`か`en`) の言語で書く。既定は、依頼が日本語でも`en`。
- 箇条書きは、日本語は体言止め (「〜を追加」「〜へ移動」)、英語は命令形にする。
- 関連するIssueは`Related to #N`と書く。
- 状態遷移の図は、Mermaidの`stateDiagram-v2`で書く。
- ファイル構成を変えることが決まっていれば、変更をtree形式の`diff`ブロックで示す。
- 見出しは、`.github/ISSUE_TEMPLATE/`があればそれに従い、無ければ種別ごとに次のもの (`ja`なら和訳) を使う。書くことが無い見出しは省く。
  - 不具合 (`bug`): Summary, Expected Behavior, Steps to Reproduce
  - 機能・改善 (`enhancement`): Background & Summary, Specifications & Requirements
  - テストの追加 (`test`): Summary & Purpose, Test Scenarios to Implement
  - 調査: Background & Question, What to Investigate
  - それ以外: Background, Purpose & Summary
  - どの種別でも最後に置くもの: 📌 Considerations & Research, Acceptance Criteria
- labelは、上の種別に添えたものと、対象の領域に合うものを、既存のものから付ける。
