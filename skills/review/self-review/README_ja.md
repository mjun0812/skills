# self-review

[English](README.md)

自分で書いた変更を敵対的にコードレビューし、検証を通過した指摘だけをチャットへ返す。PRの作成前後に、自分の変更を自己採点するために使う。対象はbranchの変更(baseとのmerge-base以降のcommitと未commit変更)を基本とし、引数を省略するとbranchの状態から対象を提案する。commitを指定すればその1 commitを対象にする。変更を一時worktreeへsnapshotとして固定し、重点の異なる2つのFinder SubAgentが指摘候補を探す。PRのタイトルと本文を変更目的に使う場合は、Claim SubAgentがPR本文の主張を実コードで確かめる。すべての候補は独立したVerifier SubAgentが実コードを実行して反証を試みる。確定した指摘には、再現できたかどうかを示す確信度と、影響を付ける。再現できて影響が中以上の指摘と、再現できなくても影響が高い指摘を要修正として、それ以外の確定指摘を参考として出力する。あわせて、変更全体の影響を高・中・低の1段階と短い段落で示す。

PRがあっても、レビューやcommentはGitHubへ投稿しない。PRを他人の立場でレビューして投稿するには`github-pr-review`を使う。

## 使い方

- 「自分の変更を厳しくレビューして」
- 「PRを出す前にself reviewして」
- 「このcommitをself reviewして」

```text
/self-review
/self-review --base origin/feat/parent
/self-review HEAD~1
/self-review --spec .mjun/briefs/add-export.md
```

## 引数

| 引数             | 効果                                                                                                                                                                                       |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `commit`         | レビューするcommit。指定時は対象を提案しない。                                                                                                                                             |
| `--base <ref>`   | branchの変更の起点。指定時は対象を提案せず、branchの変更をレビューする。省略時は現在のbranchのopen PRのbase branch、PRが無ければ`gh`が解決するrepositoryのdefault branch。                 |
| `--spec <path>`  | 変更が満たすべき完了条件を書いた仕様のファイル(briefや設計doc)。指定時は、Claimが完了条件を実行して確かめる。                                                                              |
| `--prior <path>` | 以前のレビューの指摘と、指摘ごとの対応(修正済み、または見送りとその理由)を書いたファイル。指定時は、見送りで決着した指摘を繰り返さず、修正済みとされた指摘は修正が足りているかを確かめる。 |

## 動作

- `commit`と`--base`のどちらも指定しない場合は、baseより先のcommit数と未commit変更の有無から対象を決める。候補が1つなら質問せずに進み、複数あれば変更量を添えて選択肢を示す。branchの変更を推奨にする。

  | baseより先のcommit | 未commit変更 | 対象                                                      |
  | ------------------ | ------------ | --------------------------------------------------------- |
  | 0                  | なし         | 対象なしとして終了                                        |
  | 0                  | あり         | 未commit変更のみ                                          |
  | 1                  | なし         | branchの変更                                              |
  | 2以上              | なし         | branchの変更 / 最新commitのみ から選ぶ                    |
  | 1以上              | あり         | branchの変更 / 未commit変更のみ / 最新commitのみ から選ぶ |

  HEADがmerge commitの場合は、取り込んだ他人の変更をレビューしないよう「最新commitのみ」を選択肢から外す。

- commitを省略すると、baseとHEADのmerge-baseからHEADまでのcommitと、未commit変更をまとめて対象にする。`--base`を省略した場合は、PRのbase repositoryを指すremoteからbase branchをfetchして使うので、fork構成でも古い`origin/main`をbaseにしない。ただし、PRがまだ無く`upstream` remoteも無いforkでは、`gh`がfork自身を返すため`origin/main`がbaseになる。対象がbranchの変更でopen PRがあり、`--base`を省略したかPRのbaseと同じ値を指定した場合は、そのタイトルと本文を変更目的として`snapshot-review`へ渡す。remoteが無い、offlineなどでbaseを解決できない場合は、未commit変更があれば未commit変更のみをレビューし、無ければ`--base`の指定を求める。
- commit指定時は、そのcommitとfirst parentの差分だけを対象にする。root commit、checkoutしていないbranchやPRは対象外。
- `scripts/self_review_snapshot.sh`がsnapshot用のworktreeを`/tmp/self-review.*`に作る。レビューはこのsnapshotだけを読み、ユーザーのworking treeは変更しない。
- レビューは[`snapshot-review`](../snapshot-review/README_ja.md) skillが行う。変更の説明、変更履歴、diff、snapshotを渡し、確定指摘と変更全体の影響を受け取る。Claimは、PRのタイトルと本文を変更目的として使う場合と、`--spec`を指定された場合に起動させる。`--spec`の仕様と`--prior`の指摘もそのまま渡す。直した差分だけを見直すときは、`--base`に前回レビューしたcommitを、`--prior`に前回の指摘と対応を指定する。確信度は、Verifierが再現できたものを「高」、コードを読んで到達を確かめただけのものを「中」とする。
- 変更全体の影響は、出力の`## 指摘事項`の前に`## 変更の影響`の節として載せる。`snapshot-review`が返さなかった場合は節を出力しない。変更全体の影響はVerdictを変えない。
- `snapshot-review`がレビューできなかった場合は中止し、原因を報告する。
- 出力の前に、snapshotがagentに変更されていないことを確かめる。branchの変更か未commit変更のみが対象なら、元のrepositoryのHEADとworking treeがsnapshot作成時から変わっていないことも確かめる。どちらかが変わっていればレビュー結果を破棄し、再レビューが必要なことだけを報告する。
- `hunk`があれば、指摘を対象差分の上にnoteとして表示する。このrepositoryのhunk sessionがあればその表示を対象差分へ切り替え、無ければHerdrのpaneでhunkを起動する。以前のself-reviewが付けたnoteだけを消し、他のagentやユーザーが付けたnoteは残す。以前のnoteでも、返信が付いているものは消さずに残す。diffのhunk外を指す指摘はhunkには表示せず、件数だけを報告する。hunk sessionが無く、Herdr外で実行している場合と、hunk sessionが無く指摘も0件の場合は、hunkへの表示をスキップする。
- Verdictは要修正の指摘が1件以上なら`CHANGES_REQUIRED`、0件なら`PASS`になる。参考の指摘はVerdictを変えない。指摘は1つの一覧表と指摘ごとの詳細で出力する。表の列は、場所、指摘、影響、確信度で、影響の高い順、同じ影響なら再現できたものを先に並べる。冒頭にはレビュワー名とmodelの名前も記載する。hunkへ表示した場合も、すべての指摘をチャットへ出力する。ファイル保存やGitHubへの投稿はしない。
- 最後にsnapshotのcleanupを試みる。作成時のHEAD、ファイル内容、indexから変化がなく、新しいuntracked fileもない場合だけ、初期入力のコピーをsnapshot内でrestoreしてから`git worktree remove`で削除する。調査中の編集、新しいcommit、削除拒否があればworktreeを残し、パスと理由を報告する。作成失敗時の部分的なworktree、親ディレクトリ、レビュー資料も残す。拒否された削除を別の方法で実行しない。元のrepositoryへreset、restore、stash、checkout、cleanは実行しない。hunkのsessionとnote、hunkを起動したpaneは残す。

## 依存

- Skill: [`snapshot-review`](../snapshot-review/README_ja.md)
- `git`、`jq`、bash。`--base`を省略したときのbaseの解決とPRの情報の取得には`gh`
- 任意: [`hunk`](https://github.com/modem-dev/hunk)。hunk sessionが無いときにpaneを開くには[Herdr](https://github.com/herdrdev/herdr)

手順の詳細は[SKILL.md](SKILL.md)を参照。
