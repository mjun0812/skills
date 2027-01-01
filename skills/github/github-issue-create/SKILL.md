---
name: github-issue-create
description: バグ報告やメモの内容を確かめて、GitHub Issueを起票する。
allowed-tools: Bash(gh:*), Bash(git log:*), Bash(git blame:*), Bash(ls:*), Bash(mktemp:*), Read, Write, Glob, Grep, WebSearch, WebFetch
---

# GitHub Issueの起票

依頼と会話の内容を、コードと公式資料で確かめてから、Issueを1件作る。未決の選択肢は「考慮・調査事項」に並べ、解決策は選ばない。

- `gh`の認証に失敗したら、`gh auth login`の実行を頼んで止まる。
- 同じ問題のopen Issueがあれば、作らずにそれを示し、新しく作るか、やめるかを尋ねる。同じ症状でclosedのIssueがあれば、番号と状態も伝える。
- 裏取りはヒット箇所と呼び出し元・先の1段までにとどめ、原因の深掘りや解決策の比較はしない(1回で確認できなければ未確認とする)。主張は確認済み・推測・未確認に分け、確認済みの事実にはcommit hashや出典URLを添え、推測や未確認は仮説や調査事項として書いて決めつけない。
- タイトル、本文の全文、labelの案と、素材と違っていた点をチャットに示す。この案で起票してよいかを尋ね、承認を得てから、本文をMarkdownファイルへ書き出して`gh issue create --title "<title>" --body-file <file>` (labelや画像があれば`--label`や`--attach`を添える)で作る。
- 作成後に`gh issue view`で本文を確かめ、URL・タイトル・labelを報告する。未決事項があれば、実装前に何を決める必要があるかを案内して起票を終える。
- public repositoryのIssueとweb検索に、private repositoryの名前・URL・固有の情報を書かない。

## 書き方

- タイトル・見出し・本文は、案の段階から英語で書く。日本語で会話していても、`language: ja`など日本語での起票を指定されたときだけ日本語にする。
- 箇条書きは、日本語は体言止め (「〜を追加」「〜へ移動」)、英語は命令形にする。
- 関連するIssueは`Related to #N`と書く。
- 状態遷移やファイル構成の変更を示すときや、画像を添付するときは[図と画像の規則](references/visuals.md)を読む。

## テンプレート

repositoryの`.github/ISSUE_TEMPLATE/`に該当するものがあればその見出しに従う。無ければ種別と起票言語に合うファイルを読み、そこにある見出しを順に使う。書くことがない見出しは省く。

| 種別         | 英語                                                            | 日本語                                                             |
| ------------ | --------------------------------------------------------------- | ------------------------------------------------------------------ |
| 不具合       | [bug_report](references/ISSUE_TEMPLATE/bug_report.md)           | [bug_report](references/ISSUE_TEMPLATE_JA/bug_report.md)           |
| 機能・改善   | [feature_request](references/ISSUE_TEMPLATE/feature_request.md) | [feature_request](references/ISSUE_TEMPLATE_JA/feature_request.md) |
| テストの追加 | [test](references/ISSUE_TEMPLATE/test.md)                       | [test](references/ISSUE_TEMPLATE_JA/test.md)                       |
| 調査         | [research](references/ISSUE_TEMPLATE/research.md)               | [research](references/ISSUE_TEMPLATE_JA/research.md)               |
| その他       | [task](references/ISSUE_TEMPLATE/task.md)                       | [task](references/ISSUE_TEMPLATE_JA/task.md)                       |

labelはテンプレートの`labels`と、対象の領域に合うものを既存のlabelから選ぶ。
