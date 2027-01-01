# github-resolve-pr-comment

[English](README.md)

PRのレビューコメントを確認し、コードや仕様で妥当性を検証したうえで、必要な修正と返信を行うSkill。inline review thread、review本文、PRコメントの3種類をすべて対象にする。修正はcommit・pushし、未解決の全threadへ返信する。GitHubへ投稿するのはこの返信だけで、全コメントの対応結果はチャットに表示する。

「レビューコメント来てるよ」「レビューコメントに対応して」のような通常の依頼は、本skillを呼ぶ[`github-pr-fix`](../github-pr-fix/README_ja.md)が受ける。本skillは、名前で指定したときと、現在の作業ツリーでレビューコメントだけに対応させるときに使う。

## 使い方

- 「github-resolve-pr-commentでレビューコメントに対応して」
- 「このworktreeでレビューコメントだけに対応して」

```text
/github-resolve-pr-comment
/github-resolve-pr-comment 123 --dry-run
```

## 引数

| 引数        | 効果                                                                                     |
| ----------- | ---------------------------------------------------------------------------------------- |
| `PR number` | 対応するPR。省略時は現在のbranchのPR。現在のbranchにPRが無ければ、何も変えずに終了する。 |
| `--dry-run` | 検証結果と対応方針のみを提示する。ファイル編集、commit、push、返信は行わない。           |

## 動作

- 妥当な指摘は、確認を求めずに修正してcommit・pushする。事実と違う指摘などは変更せず、根拠を返信する。
- 大きな設計変更になる指摘と、意図が分からない指摘は、編集する前にユーザーへ確認する。
- 情報共有や、レビュアーが取り下げた指摘も含めて、未解決のthreadすべてに返信する。解決済みのthreadはスキップする。
- review本文とPRコメントには、GitHub上で返信しない。回答はチャットに書く。
- commitメッセージと返信は、PRのタイトルと本文の言語で書く。曖昧なら英語にする。
- `jafix`が使える環境では、日本語の返信を投稿前に確認する。

- [未解決のthread](scripts/fetch_review_threads.sh)を取得し、[返信用のスクリプト](scripts/post_review_reply.sh)でthreadごとに返信する。報告書式は[日本語](references/comment_summary_template_ja.md)と[英語](references/comment_summary_template.md)を用意している。

## 依存

- `git`、`gh`、`bash`、`jq`

手順の詳細は[SKILL.md](SKILL.md)を参照。
