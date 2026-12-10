# mjun-implement

[English](README.md)

承認済みのspecやbriefを起点に、task単位の実装、Acceptance Criteriaの照合、commit、選ばれた方法での配送(PR作成、local commit、base branchへのfast-forward merge)までを一気通貫で行う。メイン会話が検査、worktree、SubAgentへの受け渡し、結果の検証を担い、実装とレビューはSubAgentに任せる。specの作成、磨き上げ、承認には[`mjun-specify`](../mjun-specify/README_ja.md)を使い、spec・brief・設計docのどれも無い作業の依頼は[`mjun-start`](../mjun-start/README_ja.md)が作業の種類へ振り分ける。

## 使い方

- 「#Nを実装して」
- 「このspecを実装して」
- 「実装してPRまで」

```text
/mjun-implement #123
/mjun-implement .mjun/specs/<slug> --pr
/mjun-implement .mjun/briefs/<slug>.md --no-pr
/mjun-implement docs/design.md --merge
```

## 引数

| 引数      | 効果                                                                                                                                                     |
| --------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `source`  | 実装対象(必須)。GitHub Issue番号(`#123`または`123`)、`.mjun/specs/<slug>`のLocal specディレクトリ、`.mjun/briefs/<slug>.md`のbrief、単発Markdownのパス。 |
| `--pr`    | 実装をPRとして届ける。                                                                                                                                   |
| `--no-pr` | PRを作らず、local commitまでで終える。base branchへのmergeはしない。                                                                                     |
| `--merge` | base branchへfast-forward mergeして届ける。pushはしない。                                                                                                |

## 動作

- sourceの種類でmodeが決まる。Local specのディレクトリはspec mode、briefと単発Markdownはdoc modeになる。briefのfrontmatterの`kind`(`bug` / `refactor` / `perf` / `feature`)は、implementerとreviewerに渡す観点を変える。
- Issue番号は、`Source: #<番号>`を持つactiveなspecを探してspec modeで進める。無ければmjun-startへ渡して終了する。spec・brief・設計docのどれも無い依頼も、依頼内容を添えてmjun-startへ渡して終了する。
- 実装はcontractのScopeの外へ広げない。contractに無い追加要求は、現在のtaskを終えた時点で止め、specの磨き直しが先に必要であることを案内する。
- repositoryに残るものとGitHubへ出すものに、task ID、AC番号、`.mjun/`のパスなど、spec内部の識別子を書かない。`scripts/check_internal_ids.sh`で機械的に確かめ、検出されたら書き換える。
- SubAgentの完了主張は検証の代わりにしない。判定は、メイン会話が`scripts/run_checks.sh`で実行した検査、reviewerとverifierの判定、メイン会話自身の照合だけで行う。
- 作業は次の順に進む。

  1. 内容の確認とtaskキューの構築: spec modeでは`scripts/check_spec_format.sh`で形式を確かめる。`approval: approved`でないspecや、`design.md`か`skeleton.patch`が無い場合、doc modeで方針の判断に要る情報が欠けている場合、依存先のspecがactiveのまま残っている場合は中止する。`Status: tentative`のdecision、closedのIssue、取り込み後のIssueの変化は、ユーザーに確認する。taskキューは、spec modeでは`tasks.md`(無ければ分解規則に従って作る。Acceptance Criteriaが24件以下ならspec全体を1 taskにする)、doc modeでは会話内のキューである。`Status: done`のtaskは飛ばしてresumeする。`--pr` / `--no-pr` / `--merge`が未指定なら、worktreeを作る前に確認する。
  2. worktreeの作成: `<repo-root>/.tmp/<repo-name>-worktrees/<branch>`に、`<type>/<slug>`(Issue番号があれば`<type>/<N>-<slug>`)のbranchを作る。呼び出し元がこのtaskのために用意したworktreeならそれを使う。Git管理外の`.mjun`へのsymlinkを張る。検証手順(`.mjun/verify/README.md`)が無ければ、実装と並行して作らせる。
  3. 実装: spec modeでは、最初のtaskの前に`skeleton.patch`を当て、Acceptance Criteriaのテストだけが失敗することを確かめる。ACのテストは実装の間ハッシュで保護し、変えさせない。taskは1つずつ直列に処理する。implementer SubAgentが実装と検査を作り、メイン会話が検査(`scripts/run_checks.sh`)と機械的な確認(`scripts/check_mechanical.sh`)を実行し、reviewer SubAgentがAcceptance Criteriaを敵対的に確かめる。通ったtaskは、メイン会話がcommitしてdoneにする。taskが実装したdecisionのうち、より単純な方法や既存の慣例を採らなかったものと、制約やtrade-offを受け入れたものは、理由をcommitの本文に書く。差し戻しは同一taskで2周までで、収束しなければdebugger SubAgentが原因を分類する。それでも解決しないtaskはblockedにして、独立したtaskを続ける。
  4. 整理とfeature単位の検証: reviewerのNOTESに構造を変える指摘があるときだけrefactorer SubAgentで整理する(briefを起点にした場合は省く)。次に全検証コマンドを実行し、fresh contextのverifier SubAgentが完了条件を1件ずつ実物の操作で確かめる。判定は`GO`、`MANUAL_VERIFY_REQUIRED`(人間が確かめることを結果に示す)、差し戻し(2周まで)のどれかである。レビューで2回以上出た書き方の指摘は、localのlintにする。
  5. 配送: 残りの変更をcommitし、base branchへ`git rebase`で再同期して検査をやり直す(conflictは自動で解決せず中止する)。`--pr`は、PRを作り、`Source: #N`があれば本文に`Closes #N`があることを確かめる。`--no-pr`は、commitで終える。`--merge`は、メインrepositoryがbase branchをcheckoutしていて未commit変更が無いときだけ`git merge --ff-only`で取り込み、pushはしない。配送を終えたspecとbriefは`status: done`にし、以後の逆引きから外す。
  6. 結果と後片付け: `## 実装結果`として、`COMPLETE`か`PARTIAL`、PR、検査、Acceptance Criteriaごとの判定と証拠、Blocked Tasks、Follow-upsなどを示す。この実行で作ったworktreeは、成果を失わない範囲で片付ける。`--pr`と`--merge`で成功したときはworktreeとlocal branchを削除し、`--no-pr`ではworktreeだけを削除する。失敗や中止ではworktreeとbranchを残して報告する。

## 依存

- Skill: [`git-commit`](../../git/git-commit/README_ja.md)、[`github-pr-create`](../../github/github-pr-create/README_ja.md)、[`mjun-start`](../mjun-start/README_ja.md)
- 相対パスで読む他のmjun-*のファイル: [`mjun-principles`](../mjun-principles/README_ja.md)の`principles/`、[`mjun-verify`](../mjun-verify/README_ja.md)の`SKILL.md`と`templates/feature.md`、[`mjun-rule-lint`](../mjun-rule-lint/README_ja.md)の`SKILL.md`と`scripts/`。これらのskillも一緒にinstallされている必要がある
- 任意: [`agent-browser`](https://github.com/vercel-labs/agent-browser)。verifierが画面を持つ変更を実ブラウザで操作するときに使う
- `git`、`gh`、`zsh`、`shasum`、`tsort`。任意で`gitleaks`(無ければsecretsの確認は`NOT_RUN`になる)

手順の詳細は[SKILL.md](SKILL.md)を参照。
