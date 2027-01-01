# mjun-implement

[English](README.md)

[`mjun-start`](../mjun-start/README_ja.md)が書いたbriefや単発の設計docを起点に、実装、Acceptance Criteriaの照合、commit、選ばれた実装後の操作(PR作成、local commit、base branchへのfast-forward merge)までを一気通貫で行う。メイン会話が内容の確認、worktree、実装と検査、commit、指摘の修正を担い、レビューと独立検証・原因調査は実装に関わっていないfresh contextのSubAgentに任せる。brief・設計docのどちらも無い作業の依頼は、mjun-startが作業の種類へ振り分ける。

## 使い方

- 「#Nを実装して」
- 「このbriefを実装して」
- 「実装してPRまで」

```text
/mjun-implement #123 --pr
/mjun-implement .mjun/briefs/<slug>.md --no-pr
/mjun-implement docs/design.md --merge
```

## 引数

| 引数                | 効果                                                                                                                             |
| ------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| `source`            | 実装対象(必須)。GitHub Issue番号(`#123`または`123`)、`.mjun/briefs/<slug>.md`のbrief、単発Markdownのパス。                       |
| `--pr`              | 実装後にPRを作る。                                                                                                               |
| `--no-pr`           | PRを作らず、local commitまでで終える。base branchへのmergeはしない。                                                             |
| `--merge`           | base branchへfast-forward mergeする。pushはしない。                                                                              |
| `--external-review` | `reviewer` SubAgentの代わりに、`mjun-review-loop`で別のagentへレビューを任せる。依頼が同じことを文で求めているときも有効になる。 |
| `--pr-review`       | `reviewer` SubAgentの代わりに、PRを自動でレビューするbotに任せ、PRの作成後に指摘へ対応する。`--pr`のときだけ有効。               |

## 動作

- sourceはどれもMarkdownの文書で、その本文をcontractとして進める(doc mode)。briefのfrontmatterの`kind`(`bug` / `refactor` / `perf` / `feature`)は、実装で従う観点と、`reviewer` SubAgentがレビューで確かめる観点を変える。
- Issue番号は、`.mjun/briefs/`から`status: active`で`Source: #<番号>`を持つbriefを探して進める。無ければIssue番号を添えてmjun-startへ渡して終了する。brief・設計docのどちらも無い依頼も、依頼内容を添えてmjun-startへ渡して終了する。
- 実装はcontractに書かれた範囲の外へ広げない。contractに無い追加要求は、依頼文に一緒に書かれていても実装せず、contractの範囲だけをcommitして止め、sourceの書き直しが先に必要であることを案内する。
- repositoryに残るものとGitHubへ出すものに、`.mjun/`のパスなど、作業の内部の識別子を書かない。`scripts/check_internal_ids.sh`で機械的に確かめ、検出されたら書き換える。
- 完了の判定を自己評価だけに頼らない。判定は、メイン会話が`scripts/full_checks.sh`で実行した検査、実装に関わっていない`reviewer` SubAgent(または`--external-review`・`--pr-review`)の判定、`verifier`の判定で行う。
- 作業は次の順に進む。

  1. 内容の確認: 方針の判断に要る情報が欠けている場合は中止する。本文に残る要確認の論点とclosedのIssueは、ユーザーに確認する。`--pr` / `--no-pr` / `--merge`が未指定なら、worktreeを作る前に確認する。
  2. worktreeの作成: base branchから`<type>/<slug>`(Issue番号があれば`<type>/<N>-<slug>`)のbranchを常に新規に作る。呼び出し元がこの作業のために用意したworktreeならそれを使う。Git管理外の`.mjun`へのsymlinkを張る。[検証手順](#検証手順)(`.mjun/verify/README.md`)が無ければ、実装と並行して作らせる。
  3. 実装: メイン会話がcontractの全完了条件を実装して検査を作り、`scripts/full_checks.sh`で検査(`scripts/run_checks.sh`)と機械的な確認(`scripts/check_mechanical.sh`)を通してから`scripts/commit_checked.sh`でcommitする。完了条件に検査があるとみなすのは、検査のファイルに番号だけの行(`# 3`)があり、すぐ次の行がコマンドである場合だけである。実装したdecisionのうち、より単純な方法や既存の慣例を採らなかったものと、制約やtrade-offを受け入れたものは、理由をcommitの本文に書く。同じ原因で2回直しても検査を通せないときや完了条件を満たせないときは、fresh contextの`debugger` SubAgentが原因を分類する。それでも満たせない完了条件が残れば、満たした完了条件までをcommitして`PARTIAL`で終える。
  4. レビューと実物の確認: 実装の後に、実装に関わっていないfresh contextの`reviewer` SubAgentがbranch全体を1回レビューする。差分を読み、崩れそうだと見た入力を実物で試して、疑いは試してから判定する。検査を弱める変更(skip、assertの削除、警告の抑制、閾値の緩和)は、機械的な確認が挙げた候補と差分から拾い、確かめられなくなった振る舞いに完了条件上の理由があるかを判断する。候補は検査の移動や統合でも挙がるので、挙がっただけでは指摘にしない。検査の検出力が疑わしいときだけ、コピーの実装を書き換えてその検査が落ちるかを確かめる。画面の表示や操作を述べる完了条件のうち、検査が実物の画面を操作していないものがあるときだけ、`verifier` SubAgentがその完了条件を実物の操作で確かめる。メイン会話が指摘をまとめて1回で直す。差し戻して確かめ直すのは、動作の誤り(完了条件の未達、回帰、範囲外の変更など)だけで、直した差分だけを見る(2周まで。収束しなければ`debugger`が原因を分類する)。検査の不足、規約の違反、事実と違う文書は、直した後に全検査を通して終え、レビューし直さない。引用できる規約の無い好みの指摘は出さない。動作の誤りを直すときは、指摘された入力だけでなく、崩れた前提を直し、入力の組み合わせを変更前の版と比べて、同じ原因の別の失敗を残さない。判定は`GO`、`MANUAL_VERIFY_REQUIRED`(人間が確かめることを結果に示す)、`NO-GO`(必要なレビューの結果を得られないか、修正が収束せずに中止)のどれかである。自己レビューで代用しない。`--pr`と`--pr-review`を併用するときだけ、PRを作ってからbotのレビューを受ける。2回以上出た規約の指摘は、localのlintにする。`--external-review`では、`reviewer` SubAgentを起動せず、contractを仕様として[`mjun-review-loop`](../mjun-review-loop/README_ja.md)を呼び、別のagentのレビューを指摘がなくなるまで繰り返す。指摘は動作の誤りとしてメイン会話が直す。検査を弱める候補の確認と画面の確認は、メイン会話と`verifier`が行う。
  5. 実装後の操作: 残りの変更をcommitし、base branchへ`git rebase`で再同期して検査をやり直す(conflictは自動で解決せず中止する)。`--pr`は、PRを作り、`Source: #N`があれば本文に`Closes #N`があることを確かめる。`--no-pr`は、commitで終える。`--merge`は、メインrepositoryがbase branchをcheckoutしていて未commit変更が無いときだけ`git merge --ff-only`で取り込み、pushはしない。`--pr-review`は、PRを作った後にbotのレビューを待ち(上限15分)、指摘を確かめて直し、pushと返信を最大3回繰り返す。botは`scripts/review_bot.sh`で見分け、CodexとcubicのGitHub Appに対応する。この操作を終えたbriefは`status: done`にし、以後の逆引きから外す。
  6. 結果と後片付け: `## 実装結果`として、`COMPLETE`か`PARTIAL`、PR、検査、`reviewer`が実物で試した入力の件数、`verifier`を起動したときはAcceptance Criteriaの判定の件数と通らなかったもの、未達の完了条件、Follow-upsなどを示す。この実行で作ったworktreeは、成果を失わない範囲で片付ける。`--pr`と`--merge`で成功したときはworktreeとlocal branchを削除し、`--no-pr`ではworktreeだけを削除する。失敗や中止ではworktreeとbranchを残して報告する。

## 検証手順

検証手順は、agentがアプリをユーザーと同じように起動・操作して確かめるための文書である。Git管理外の`.mjun/verify/`に置き、repositoryに無いときに一度だけ、verify-author SubAgentが実装と並行して作る。`reviewer`と`verifier`は実装した変更を実物で確かめるときに、[`mjun-start`](../mjun-start/README_ja.md)は小さな変更を動かして確かめるときに、この文書を読む。

```text
.mjun/verify/
├── README.md           # 検証手順。起動、状態確認、操作、証拠、片付け、補助script
├── features/
│   ├── README.md       # 機能マップの索引と、全機能に共通の前提
│   └── <feature>.md    # 1機能1ファイル
└── scripts/            # 補助script。`zsh <script>`で呼ぶ
```

- verify-authorは、ユーザーが触る面、起動方法、操作の手段、取れる証拠、他のインスタンスと並べて動かすための隔離の5点を、コードと文書から調べる。checkoutが手を入れずにbuild・起動できなければ、何も書かずに原因を報告し、実装は検証手順なしで続く。
- 検証手順と、主な機能3〜5件の機能ファイルを書いた後、書いた手順を自分で1回通しで実行する。残すのは、実際に動いたコマンドと、観察した結果だけである。期待と違う振る舞いは、不具合の疑いとして機能ファイルの「注意点」に書き、直さずに報告する。
- ユーザーへは質問しない。外部サービスの認証情報のように、コードから観察できない前提が要る機能は、到達できない機能として報告する。
- 実装の判定が`GO`か`MANUAL_VERIFY_REQUIRED`のときは、メイン会話が今回の機能を機能マップへ足す。書くのは、実物を操作して確かめたものだけである。
- スクリーンショットや出力の記録などの証拠は、`.mjun/evidence/<branch名>/`に置く。repositoryの`.gitignore`は変えない。

[実装と検証](references/implementation.md)、[行き詰まったときの手順](references/recovery.md)、[レビューから片付けまで](references/validation-and-delivery.md)に手順を分けている。

## 依存

- Skill: [`git-commit`](../../git/git-commit/README_ja.md)、[`github-pr-create`](../../github/github-pr-create/README_ja.md)、[`mjun-start`](../mjun-start/README_ja.md)、[`mjun-review-loop`](../mjun-review-loop/README_ja.md)(`--external-review`のとき)、[`github-resolve-pr-comment`](../../github/github-resolve-pr-comment/README_ja.md)(`--pr-review`のとき)
- 相対パスで読む他のmjun-*のファイル: [`mjun-principles`](../mjun-principles/README_ja.md)の`SKILL.md`と`principles/`、[`mjun-rule-lint`](../mjun-rule-lint/README_ja.md)の`SKILL.md`と`scripts/`。これらのskillも一緒にinstallされている必要がある
- 任意: [`agent-browser`](https://github.com/vercel-labs/agent-browser)。`reviewer`と`verifier`が、画面を持つ変更を実ブラウザで操作するときに使う。verify-authorも、操作の仕組みが無いwebとElectronのアプリを動かすときに使う
- `git`、`gh`、`zsh`、`shasum`。任意で`gitleaks`(無ければsecretsの確認は`NOT_RUN`になる)と、`curl`・`tmux`(verify-authorが、HTTPのserviceとCLI・TUIのアプリを動かす手段として使う)

手順の詳細は[SKILL.md](SKILL.md)を参照。
