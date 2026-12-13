# github-pr-review

[English](README.md)

GitHubのPull Requestを敵対的にコードレビューし、検証を通過した指摘だけをレビューレポートとinline commentで投稿する。投稿前にレビューをユーザーに提示し、`--auto`を付けた場合はユーザーへの確認を省く。PR headのsnapshot worktreeを対象に、重点の異なる2つのFinder SubAgentが指摘候補を探し、Claim SubAgentがPR本文の主張を実コードで確かめる。すべての候補は独立したVerifier SubAgentが実コードを実行して反証を試みる。確定した指摘には、再現できたかどうかを示す確信度と、影響を付ける。再現できて影響が中以上の指摘と、再現できなくても影響が高い指摘を要修正事項として、それ以外の確定指摘を参考の指摘として投稿する。あわせて、変更全体の影響を高・中・低の1段階と短い段落で示す。self reviewにも対応する。

自分の変更を投稿せずに自己採点するには`self-review`を使う。

## 使い方

- 「このPRをレビューして」

```text
/github-pr-review
/github-pr-review 123
/github-pr-review 123 --auto
```

## 引数

| 引数        | 効果                                                         |
| ----------- | ------------------------------------------------------------ |
| `PR number` | レビューするPR。省略時は現在のbranchのPR。無ければ確認する。 |
| `--auto`    | ユーザーへの投稿前確認を省く。                               |

## 動作

- 1回の実行で扱うPRは1件だけ。PR headを専用worktreeにdetachedでcheckoutし、レビューはこのsnapshotだけを読む。
- レビュー範囲は`scripts/resolve_review_range.sh`が決める。base branchとのmerge-baseからPR headまでを対象にし、未mergeの別のopen PRに積み上げたPRでは、そのPRのheadから先だけを対象にする。diffなどの大きな入力は一時directoryのファイルで渡す。
- レビューは[`snapshot-review`](../../review/snapshot-review/README_ja.md) skillが行う。PRのタイトルと本文、変更履歴、diff、snapshot、失敗したCIの結果、以前の指摘を渡し、確定指摘と変更全体の影響を受け取る。Claimは常に起動させる。確信度は、Verifierが再現できたものを「高」、コードを読んで到達を確かめただけのものを「中」とする。
- `report.md`と`body.md`では、`# PR Review`の直下に概要文を置き、次に判定を載せる。変更全体の影響は判定の後に`## 変更の影響`の節(英語のレポートでは`## Change impact`)として載せる。`snapshot-review`が返さなかった場合は節を出力しない。変更全体の影響はVerdictを変えない。
- `snapshot-review`がレビューできなかった場合は、投稿、dismiss、resolveをせずに中止し、原因を報告する。
- 失敗したCIの結果は`snapshot-review`へ追加証拠として渡し、レポートの概要にも記載する。
- 同じPRに以前投稿した指摘と返信を、resolve済みも含めて`scripts/fetch_prior_findings.sh`で取得し、`snapshot-review`へ渡す。決着済みの指摘を蒸し返さないためである。
- レポートの言語(`ja`または`en`)は、PRのタイトルと本文から`scripts/render_review.py`が決める。同じスクリプトがfindings JSON(形式は`references/findings.md`)から、チャット用の全文レポート(`report.md`)、inline comment(`comments.json`)、GitHubへ投稿するreview本文(`body.md`)を生成する。
- GitHubへの投稿では、`assets/github-pr-review/`のSVGを参照するライト・ダーク対応の`<picture>`バッジで評価を表示する。`body.md`では変更全体の影響と判定をバッジにする。各指摘の影響と確信度には、`comments.json`のinline commentと`body.md`に展開するdiff外の指摘詳細でバッジを使う。`report.md`の評価と`body.md`の指摘一覧表のセルはテキストで表示する。
- 実行順や分岐が複雑な指摘では、GitHubの「発生経路」を開くと、番号付きの経路の上にMermaid図が表示される。チャット用レポートには番号付きの経路だけを載せる。
- review本文の指摘一覧表は、場所、指摘、影響、確信度を載せる。inline commentがある行は詳細へリンクする。影響の高い順に並べ、同じ影響なら再現できたものを先に載せる。Verdictは要修正事項が1件以上なら`REQUEST_CHANGES`、0件なら`APPROVE`になる。参考の指摘は、レポートとinline commentに載るが、Verdictを変えない。再現できた指摘には、再現のコマンド列と出力を載せる。
- `jafix`が使える環境では、投稿前に日本語のレビュー本文と各inline commentを確認する。
- 投稿前に、Verdict、全文レポート、dismiss・resolveの件数を提示し、投稿・修正して再提示・キャンセルを確認する。`--auto`ではこの確認を省く。
- 投稿は`scripts/post_review.sh`で行う。inline commentを下書きのreviewとして先に作り、そのURLへリンクする一覧表を本文にして公開する。公開前に失敗した場合は下書きを削除する。diffに含まれない`(path, line, side)`の指摘はinline commentにできないため、詳細をreview本文に載せる。
- self reviewでは、自分のPRにはapproveやrequest changesを投稿できないため、`COMMENT` eventで投稿する。本文のVerdict表記は変えない。
- 投稿に成功した後に限り、同じreviewerの以前のreviewをdismiss(`scripts/dismiss_my_reviews.sh`)し、そのthreadをresolve(`scripts/resolve_review_threads.sh`)する。投稿に失敗した場合は何もしない。
- レビュー中にPRのheadが進んだ場合は、確定指摘をレビューしたcommitに対する`COMMENT`として投稿し、以前のreviewには手を付けない。指摘が0件なら何も投稿しない。
- worktree、一時ref、一時directoryは、中断した場合も含めて最後に削除する。
- public repositoryへ投稿するレビューには、private repositoryの情報を書かない。

## 依存

- Skill: [`snapshot-review`](../../review/snapshot-review/README_ja.md)
- `git`、`gh`、`jq`、Python

手順の詳細は[SKILL.md](SKILL.md)を参照。
