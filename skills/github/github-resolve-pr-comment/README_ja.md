# github-resolve-pr-comment

[English](README.md)

PRのレビューコメントを確認し、コードや仕様で妥当性を検証したうえで対応方針を決め、必要な修正と返信を行うSkill。inline review thread、review summary body、PR-level issue commentの3種類をすべて対象にする。レビュアーの表記に関係なくすべてのコメントを等しく検証し、修正・不採用/議論・質問・情報共有に整理して、必要な修正をcommit・pushし、未解決の全inline threadへ返信する。GitHubへ投稿するのはこの返信だけで、全コメントの対応結果は対応サマリーとしてチャットに表示する。

「レビューコメント来てるよ」「レビューコメントに対応して」のような通常の依頼は、本skillを呼ぶ[`github-pr-fix`](../github-pr-fix/README_ja.md)が受ける。本skillは、名前で指定したときと、現在の作業ツリーでレビューコメントだけに対応させるときに使う。

## 使い方

- 「github-resolve-pr-commentでレビューコメントに対応して」
- 「このworktreeでレビューコメントだけに対応して」

```text
/github-resolve-pr-comment
/github-resolve-pr-comment 123 --dry-run
```

## 引数

| 引数        | 効果                                                                           |
| ----------- | ------------------------------------------------------------------------------ |
| `PR number` | 対応するPR。省略時は現在のbranchのPR。                                         |
| `--dry-run` | 検証結果と対応方針のみを提示する。ファイル編集、commit、push、返信は行わない。 |

## 動作

- 対応単位は未解決のthread(`isResolved=false`)で、reviewのstateや`isOutdated`では除外しない。解決済みのthreadはスキップする。
- 同じ話題は1件にまとめ、inline threadを優先する。同じreviewerが明示的に撤回した指摘は除外する。
- レビュアーの表記(重要度ラベル・強弱の表現・review state)や投稿者(人間・bot)に関係なくすべてのコメントを等しく扱い、対象コード・呼び出し元・テスト・仕様・git履歴で事実関係を裏取りしてから対応を決める。妥当かつスコープ内の指摘は修正し、事実誤認・既に対処済み・仕様と矛盾・過剰設計・スコープ外・リスクが利得を上回る指摘は変更せず根拠を返信する。質問には事実を確認して回答し、情報共有は確認した旨を返信する。
- コード変更はPRの言語(タイトルと本文から検出し、曖昧なら英語)のcommit messageでcommit・pushする。コード変更が無ければcommitとpushはスキップする。
- inline threadへの返信は、threadの先頭commentに対して`scripts/post_review_reply.sh`で投稿する。本文は必ずファイルで渡す。`jafix`が使える環境では、日本語の返信を投稿前に確認する。ひと言の返信は対象外とする。
- review summary bodyとPR-level issue commentには、GitHub上で返信しない。対応結果は対応サマリーに記載する。
- 対応サマリーは`references/comment_summary_template.md`または`_ja`に従い、最終出力としてチャットに表示する。GitHubへは投稿しない。
- commentの意図が不明確な場合や大きな設計変更が必要な場合は、実行前にユーザーへ確認する。

## 依存

- `git`、`gh`、`jq` CLI

手順の詳細は[SKILL.md](SKILL.md)を参照。
