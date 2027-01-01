# github-pr-create

[English](README.md)

現在のbranchをpushしてPull Requestを作成する。タイトルと本文は、base branchとの差分とcommitから生成する。labelはrepositoryの既存labelから選び、assigneeは常に`@me`にする。

Issueの起票には[`github-issue-create`](../github-issue-create/README_ja.md)を使う。Issueの実装からPR作成までを一気通貫で行うには、最後に本skillを呼ぶ[`github-issue-resolve`](../github-issue-resolve/README_ja.md)を使う。

## 使い方

- 「PR作って」
- 「pull request作成して」

```text
/github-pr-create
/github-pr-create --draft
/github-pr-create --dry-run
/github-pr-create language=ja
```

## 引数

| 引数        | 効果                                                                                                              |
| ----------- | ----------------------------------------------------------------------------------------------------------------- |
| `language`  | PRのタイトルと本文の言語(`ja`、`en`)。省略時はrepositoryのPR templateの言語、templateが無ければ会話の言語に従う。 |
| `spec`      | 解決するIssueの番号。呼び出し元のskillから渡される。                                                              |
| `--draft`   | draft PRとして作成する。                                                                                          |
| `--dry-run` | タイトル、本文、base、headを提示する。pushとPRの作成は実行しない。                                                |

## 動作

- 現在のbranchのPRが既にある場合は、commitもpushもせず、URLと状態を表示して終える。
- 未commitの変更は、PRの言語を渡して`git-commit`でcommitする。default branchにいる場合は、branchを作成する。どちらもユーザーの承認を待たずに進める。
- base branchは、会話で明示したもの、無ければdefault branchを使う。ほかのopen PRに積み上がっている場合は、そのPRのhead branchを使う。選んだ理由も報告する。
- pushに履歴の書き換えが要る場合は、ユーザーに確認する。
- repositoryのPR templateがあれば、見出しと順序を保って埋める。無ければ「概要」「関連Issue」「使い方」「破壊的変更」「検証」のうち、該当する節だけを置く。「概要」と「関連Issue」だけの場合は、「概要」の見出しを省く。
- ファイルの追加・削除・移動・改名はtree形式の`diff`で、状態遷移や複数の関数にまたがる処理の流れの変化は図で示す。
- 既存の挙動を変えた場合は、diffの外の呼び出し元への影響も調べる。
- CIが実行するコマンドの結果と、コードから分かる変更点は書かない。
- public repositoryのPRには、private repositoryの情報を書かない。

本文のひな形は[日本語](references/pr_template_ja.md)と[英語](references/pr_template.md)を用意している。図や画像は[図と画像の規則](references/visuals.md)に従う。

## 依存

- commitのための[`git-commit`](../../git/git-commit/README_ja.md)
- `git`と`gh` CLI
