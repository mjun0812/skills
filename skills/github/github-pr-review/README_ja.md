# github-pr-review

[English](README.md)

GitHubのPull Requestを敵対的にコードレビューし、検証を通過した指摘だけをレビューレポートとinline commentで投稿する。投稿前にレビューをユーザーに提示し、`--auto`を付けた場合はユーザーへの確認を省く。PR headのsnapshot worktreeを対象に、重点の異なる2つのFinder SubAgentが指摘候補を探し、Claim SubAgentがPR本文の主張を実コードで確かめる。すべての候補は独立したVerifier SubAgentが実コードを実行して反証を試みる。確定した指摘は、すべて直す対象として投稿する。self reviewにも対応する。

自分の変更を投稿せずに自己採点するには`self-review`を使う。

## 使い方

- 「このPRをレビューして」

```text
/github-pr-review
/github-pr-review 123
/github-pr-review 123 --auto
/github-pr-review 123 --full
```

## 引数

| 引数        | 効果                                                         |
| ----------- | ------------------------------------------------------------ |
| `PR number` | レビューするPR。省略時は現在のbranchのPR。無ければ確認する。 |
| `--auto`    | ユーザーへの投稿前確認を省く。                               |
| `--full`    | 前回のレビュー以降の差分に絞らず、PR全体をレビューする。     |

## 動作

- 1回の実行で扱うPRは1件だけ。PR headを専用worktreeにdetachedでcheckoutし、レビューはこのsnapshotだけを読む。
- レビュー範囲は`scripts/resolve_review_range.sh`が決める。base branchとのmerge-baseからPR headまでを対象にし、未mergeの別のopen PRに積み上げたPRでは、そのPRのheadから先だけを対象にする。diffなどの大きな入力は一時directoryのファイルで渡す。
- 同じPRを再びレビューするときは、前回レビューしたcommitより後の変更だけから新しい指摘を探し、前回の指摘と、それより前の指摘のうちthreadが未解決のものが直ったかを1件ずつ確かめる。直っていない指摘は、「前回から未修正」の印と前回の指摘へのリンクを付けて投稿し直す。初回に見落とした問題は拾わないので、全体を見直すには`--full`を付ける。前回から新しいcommitが無い、履歴が書き換えられた、merge commitが加わった、依存PRの変更によってPRの起点が変わった、のどれかに当たれば、PR全体をレビューする。前回のレビューは`scripts/fetch_last_review.sh`が、review本文の末尾にあるcommitと起点から見つける。
- レビューは[`snapshot-review`](../../review/snapshot-review/README_ja.md) skillが行う。PRのタイトルと本文、変更履歴、diff、snapshot、失敗したCIの結果、以前の指摘を渡し、確定指摘を受け取る。Claimは常に起動させる。
- チャット用の`report.md`は、結論(指摘の件数)、指摘、レビューしたcommitの順に載せる。各指摘には場所、問題、完了条件を載せる。番号はGitHubのinline commentと同じである。
- GitHubへ投稿する`body.md`では、`# PR Review`の直下に概要文を置き、次に判定を載せる。
- `snapshot-review`がレビューできなかった場合は、投稿、dismiss、resolveをせずに中止し、原因を報告する。
- 失敗したCIの結果は`snapshot-review`へ追加証拠として渡し、レポートにも記載する。
- 同じPRに以前投稿した指摘と返信を、resolve済みも含めて`scripts/fetch_prior_findings.sh`で取得し、`snapshot-review`へ渡す。決着済みの指摘を蒸し返さないためである。
- レポートの言語(`ja`または`en`)は、PRのタイトルと本文から`scripts/render_review.py`が決める。同じスクリプトがfindings JSON(形式は`references/findings.md`)から、チャット用のレポート(`report.md`)、inline comment(`comments.json`)、GitHubへ投稿するreview本文(`body.md`)を生成する。
- GitHubへの投稿では、`assets/github-pr-review/`のSVGを参照するライト・ダーク対応の`<picture>`バッジで`body.md`の判定を表示する。
- 実行順や分岐が複雑な指摘では、GitHubの「発生経路」を開くと、番号付きの経路の上にMermaid図が表示される。発生経路と再現を載せるのはGitHubだけである。
- review本文の指摘一覧表は、場所と指摘を載せる。inline commentがある行は詳細へリンクする。再現できたものを先に並べる。Verdictは指摘が1件以上なら`REQUEST_CHANGES`、0件なら`APPROVE`になる。GitHubでは、再現できた指摘に再現のコマンド列と出力を載せる。
- `jafix`が使える環境では、投稿前に日本語のレビュー本文と各inline commentを確認する。
- 投稿前にレポートの全文を示し、投稿、修正して再提示、キャンセルのいずれかを選んでもらう。確認の質問文にも指摘一覧(番号、ファイルパスと行番号、要旨)、`report.md`の絶対パス、判定、投稿の種別、片付けるreviewとresolveするthreadの件数を載せる。`--auto`ではこの確認を省く。
- 投稿は`scripts/post_review.sh`で行う。inline commentを下書きのreviewとして先に作り、そのURLへリンクする一覧表を本文にして公開する。公開前に失敗した場合は下書きを削除する。diffに含まれない`(path, line, side)`の指摘はinline commentにできないため、詳細をreview本文に載せる。
- self reviewでは、自分のPRにはapproveやrequest changesを投稿できないため、`COMMENT` eventで投稿する。本文のVerdict表記は変えない。
- 投稿に成功した後に限り、このskillが投稿した以前のreviewを`scripts/retire_my_reviews.sh`で片付け、そのthreadをresolve(`scripts/resolve_review_threads.sh`)する。outdatedとして折りたたみ、approveとrequest changesのreviewはdismissもする。手で書いたreviewとthreadは、直ったかを確かめていないので、そのまま残す。投稿に失敗した場合は何もしない。
- レビュー中にPRのheadが進んだ場合は、確定指摘をレビューしたcommitに対する`COMMENT`として投稿し、以前のreviewには手を付けない。指摘が0件なら何も投稿しない。
- worktree、一時ref、一時directoryは、中断した場合も含めて最後に削除する。
- public repositoryへ投稿するレビューには、private repositoryの情報を書かない。

## 依存

- Skill: [`snapshot-review`](../../review/snapshot-review/README_ja.md)
- `git`、`gh`、`jq`、Python

手順の詳細は[SKILL.md](SKILL.md)を参照。
