# mjun-specify

[English](README.md)

アイデア、GitHub Issue、Markdownを、実装者が追加調査なしで着手できる仕様(`spec.md`と`design.md`)へ磨き上げ、人間の承認を得て`.mjun/specs/<slug>/`のspecファイルとして確定する。調査で決まる論点はagentが決め、人間にしか決められない論点だけを質問する。人間が読むのは、承認用の1画面の判断シートである。承認のときに選ばれれば、続けて[`mjun-implement`](../mjun-implement/README_ja.md)で実装まで進める。

作業の種類を振り分けたい依頼は[`mjun-start`](../mjun-start/README_ja.md)を使い、承認済みのspecの実装は[`mjun-implement`](../mjun-implement/README_ja.md)を使う。

## 使い方

- 「specを作って」
- 「仕様を作成して」

```text
/mjun-specify
/mjun-specify #123
/mjun-specify .mjun/specs/<slug>
/mjun-specify docs/idea.md --grill
/mjun-specify 123 --skip-trial
```

## 引数

| 引数           | 効果                                                                                                                                                                                                                                |
| -------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `source`       | 任意。GitHub Issue番号(`#123`または`123`)、GitHub URL、`.mjun/specs/<slug>`、Markdownのパスのいずれか。省略すると、会話内容を下書きとして新規specを作る。                                                                           |
| `--grill`      | Human-firstモード。agentが決められる論点も含め、すべてのdecisionを人間と決める。factsの調査はagentが行う。省略時はAgent-firstで、agentが決められる論点はagentが決め、人間にしか決められない論点と判断に迷う論点だけを人間と決める。 |
| `--skip-trial` | 一時worktreeでの最小実装(trial implementation)と骨組みを作らない。                                                                                                                                                                  |

## 動作

- specの実体は常に`.mjun/specs/<slug>/`のLocal specで、GitHub Issueは取り込みと投影にだけ使う。`spec.md`のfrontmatterは、作業状態の`status`(`active`または`done`)と、承認状態の`approval`(`pending`または`approved`)を持つ。`approval: approved`にするのは、人間が承認を選んだときだけである。`status: done`のspecはどのskillも参照せず、利用者が手で削除する。
- 成果物は`.mjun/specs/<slug>/`の`spec.md`と`design.md`である。骨組みを作ったときは`skeleton.patch`、外部調査をしたときは`research/`、試作を残すときは`prototype/`が加わる。
- 人間の時間は、人間にしか決められない論点と、1画面の判断シートでの承認だけに使う。論点は、調べれば決まるAgent-owned、人間が決めるHuman-owned、証拠が足りないEvidence-blockedの3種類に分ける。
- 用語集(`CONTEXT.md`)の置き場所は、Git管理(repo直下の`CONTEXT.md`)かローカル(`.mjun/CONTEXT.md`)かを、まだ決まっていなければrepositoryごとに1回だけ質問して決める。判断は`design.md`の`## Decisions`に書く。specは作業を終えると消えるので、後に残す理由は、[`mjun-implement`](../mjun-implement/README_ja.md)がその判断を実装するcommitのメッセージに書く。

処理は次の順に進む。

1. source解決と振り分け: Issue番号やURLは`gh`で取得し、closedなら中止する。同じIssueを`Source:`に持つactiveなspecがあれば、それを対象にする。既存のactiveなspecの境界内の依頼(sourceなしまたはMarkdown)は、質問せずにそのspecを磨き直す。小さな変更、バグ修正、1つのtaskに収まるrefactoring、性能改善のようにspec作りに当たらない依頼は、specを作らず、判定理由を添えて[`mjun-start`](../mjun-start/README_ja.md)へ渡して終える。`mjun-start`から新規機能として渡された依頼では、この判定を省く。
2. Local specの確保: IssueとMarkdownは機械的に`spec.md`へ構造化し(元のMarkdownは変更しない)、sourceが無ければ依頼内容から作る。作成・更新の前に、frontmatterを`approval: pending`へ変える。実装済みの機能の拡張は、今のコード・テスト・Issueから新しく作り、増分だけをRequirementsとAcceptance Criteriaにする。
3. 調査と論点整理: 関連コードと用語集を読み、`spec.md`のcontract構成と比べて、欠けや曖昧な点を論点にする。広い調査はSubAgentに任せ、要約と`file:line`だけを受け取る。Requirementsが10件を超える、または`design.md`のModulesが4つ以上に及ぶ見込みなら、独立したPRにできる単位への分割をHuman-owned decisionとして提案する。
4. decisionの解決と設計: Agent-ownedは自己問答で決め、確信度lowのものは`Status: tentative`として残す。Human-ownedは、選択肢と調査結果を付けて[`mjun-grilling`](../mjun-grilling/README_ja.md)へまとめて渡す。Evidence-blockedは、外部事実なら一次資料の調査、UIや状態やロジックの実物なら試作、現行コードでの実現可能性なら最小実装で証拠を集めてから、分類し直して解決する。決定は`design.md`の`## Decisions`へ反映する。Modulesの新設や公開interfaceの署名の変更を伴う設計では、型・署名・moduleの配置を骨組み(`skeleton.patch`)としてコードで書き、buildと型検査で確かめる。試作と最小実装は一時directoryか一時worktreeで行い、終了後に削除する。ユーザーのworking treeでは作業しない。
5. 承認準備: 次の4つをこの順に行う。tentativeを証拠か人間の確認で0件にする。セルフチェックで、各ACが1つのコマンドで判定できることと、Requirementごとに対応するACがあることを確かめる。さらに、Evidenceが主張を支えること、新しい振る舞いのACが変更前のtreeで通らないこと、`design.md`とACが対応していること、永続化するデータの形式を変えるなら既存データの扱いが書かれていることも確かめる。`check_spec_format.sh`で、形式と、他のactiveなspecとChange Outlineのパスが重ならないことを確かめる。[`mjun-spec-review`](../mjun-spec-review/README_ja.md)で、specが前提にする既存コードの事実をreviewする。人間への質問はtentativeの解消で終え、以降は承認の質問まで入力が要らない。reviewは、Modulesが1つで、`Owner: human`のdecisionが無いspecでは省く。指摘は、contractの明文とコードの事実に照らして妥当なものだけを反映し、再レビューはしない。
6. 判断シートの提示と承認: 人間に見せるのは、目的・やること・やらないこと・既存データの扱い・人間の決定・agentの決定・動作の例・人間の目で確かめること・残る不確実性を並べた、1画面の判断シートである。「反映する / 修正して再提示 / HTMLで内容を確認する / キャンセル」から選んでもらい、`approval: approved`にするのは「反映する」のときだけである。「HTMLで内容を確認する」を選ぶと、図つきの解説HTMLを`/tmp`に作って開く。同じ回に、実装を「PRを作る / commitまで / base branchへmergeする / 実装は始めない」のどこまで進めるかも聞く。GitHub remoteが無ければ「PRを作る」を出さず、依存先のactiveなspecがあれば、この質問自体を出さない。
7. Issueへの投影: `Source:`を持つspecは、承認した判断シートとAcceptance CriteriaをIssueへ反映する。Issueの作成者が認証ユーザーなら元の本文の下に、他のユーザーやbotなら本文を書き換えずに投影コメントへ置く。`Source:`の無いspecでIssueを作るのは、ユーザーが依頼や会話でIssueを求めたときと、複数人がIssueで作業を追っているrepositoryのときだけで、起票は[`github-issue-create`](../../github/github-issue-create/README_ja.md)に任せる。それ以外は純Localのまま終える。
8. 結果報告: Local specのパス(`Source:`があればIssue番号とURLも)、変更点、reviewの結果、解消したtentative、次の一手を報告する。
9. 実装への連結: 実装を進めると選ばれていれば、報告に続けて、Skill toolで`mjun-implement <specのディレクトリ> <--pr|--no-pr|--merge>`を確認なしで呼ぶ。実装の根拠にするのは`.mjun/specs/<slug>/`のファイルだけである。「実装は始めない」が選ばれたときと、承認の質問を出さなかったときは呼ばず、そのまま貼れる`mjun-implement`の呼び出しを1行で示して終える。

## 依存

- Skill: [`mjun-grilling`](../mjun-grilling/README_ja.md)、[`mjun-spec-review`](../mjun-spec-review/README_ja.md)、[`mjun-start`](../mjun-start/README_ja.md)、[`mjun-implement`](../mjun-implement/README_ja.md)、[`github-issue-create`](../../github/github-issue-create/README_ja.md)
- 任意: [`exhtml`](../../docs/exhtml/README_ja.md)。承認用のHTMLを作るときに使い、無ければその場で1枚の自己完結HTMLを書く
- `git`、`gh`、`zsh`。承認用のHTMLを開くには`open`
- `mjun-start`の`references/direct.md`と`mjun-implement`の`scripts/check_spec_format.sh`を相対パスで読むため、この2つのskillも一緒にinstallする必要がある
- specを置く`.mjun/`は、グローバルgitignoreでgit管理外にしておく前提である

手順の詳細は[SKILL.md](SKILL.md)を参照。
