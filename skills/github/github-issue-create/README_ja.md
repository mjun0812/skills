# github-issue-create

[English](README.md)

バグ報告・Todo・メモの内容をリポジトリと公式ドキュメントで確かめ、GitHub Issueとして1件起票する。同じ会話で確認済みの事実も使う。解決策は決めず、未決事項として書く。

## 使い方

- 「これissueにしといて」
- 「調べてからissueにして」
- 「バグ報告を起票して」
- 「Todoを起票して」

```text
/github-issue-create language=ja
```

## 引数

| 引数       | 効果                                                        |
| ---------- | ----------------------------------------------------------- |
| `language` | Issueのタイトルと本文の言語(`ja`, `en`)。デフォルトは`en`。 |

## 動作

- 同じ問題のopen Issueがある場合は、起票を止めて、それでも新規に作成するかを確認する。関連Issueは`Related to #N`として書く。
- repositoryの`.github/ISSUE_TEMPLATE/`を優先する。該当するものがなければ、種別に合わせて[英語](references/ISSUE_TEMPLATE/)か[日本語](references/ISSUE_TEMPLATE_JA/)のテンプレートを使う。空の見出しは省く。
- 図やファイル構成の差分、添付には[図と画像の規則](references/visuals.md)を使う。
- ラベルはリポジトリに既にあるものだけから選ぶ。
- ファイル構成の変更が決まっている場合は、tree形式のdiffで示す。
- public repositoryへ投稿するIssueに、privateなrepositoryの情報は書かない。
- タイトル、本文、ラベルの案と、素材と違っていた点を提示し、承認後にだけ作成する。
- 作成後にIssueを読み直し、URL、タイトル、ラベルを報告する。未決事項が残る場合は、実装前に決めるよう促す。

## 依存

- `gh` CLI(認証に失敗した場合は停止して`gh auth login`を案内する)
