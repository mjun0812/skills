# 小さな変更

誤りを後で直しても安い変更を、SubAgentを使わずにこのセッションで直す。typo、文言、設定値、小さな整理と、既存の振る舞いを変えない小さな機能追加(新しいoptionやsubcommandなど)が当たる。こうした変更は、手続きを重くしても品質が上がらず、時間とtokenだけが増えるからである。

## 条件

次をすべて満たすときだけ、この流れで進める。1つでも外れたら、合う種類へ切り替える。

- 変えるmoduleが1つ
- 永続化するデータの形式(DBのschemaや保存ファイルの形式)を変えない
- 既存の公開された振る舞い(CLIの出力、APIの応答、設定の意味)を変えない。新しい振る舞いを足すのはよい
- 調べても、人間が決めるべき分岐(依頼で決まっていない、外から見える名前、既定値、仕様の解釈)が残らない。依頼で値まで指定されていれば、その判断は済んでいる
- 既存の振る舞いの誤りを直す変更ではない(それはバグ修正)

## 進め方

1. 対象ファイルにユーザーの未commit変更があれば先に確認する。起動場所がこの依頼用のcleanなlinked worktreeで、base branch以外をcheckoutしていれば再利用する。それ以外は `wt switch --create <type>/<slug> --base HEAD --no-cd` で現在のcommitから専用worktreeを作る(`<type>` はConventional Commitsの種別、`<slug>` は英語kebab-case)。失敗したら中止する。`git worktree list --porcelain` で対象branchのworktreeを特定し、以降の編集、検査、commit、PR作成はすべてその中で行う。以下の `<repo-root>` はそのworktreeのrootを指す。メインrepositoryの `.mjun` があれば、worktree内に無い場合だけそこへのsymlinkを張る
2. 依頼が決めていない点を、コードと文書を根拠に決め、決めたことを控えておく。新しい振る舞いを足すときは、production codeを変える前に、その振る舞いを公開interfaceから確かめるテストを書き、実行して失敗することを確かめる。依頼の例と、空・該当なし・繰り返し指定のような境界を覆う。先に失敗を見ておくと、変更前から通るテスト(差分を捉えていないテスト)を書いていないと確かめられる。文言や設定値だけの変更では書かない
3. 依頼の範囲を直し、手順2のテストを通す。触るファイルに、repositoryの規約(`AGENTS.md`・`CLAUDE.md`)への既存の違反があれば、振る舞いを変えずに直せる範囲で直す。利用者向けの文書(READMEなど)に使い方が書かれていれば、足した振る舞いも書き足す
4. 変更したファイルに関係するlint、型チェック、テストを、repositoryの自動化(CI設定、タスクランナー、manifest)から選ぶ。それを1行1コマンドのファイルに書き、`zsh <skill-dir>/../mjun-implement/scripts/run_checks.sh <repo-root> <repo-root>/.mjun/runs/direct direct <commands-file>` で実行する。`.mjun/lint/` があれば、`zsh <skill-dir>/../mjun-rule-lint/scripts/run_local_lint.sh <repo-root> HEAD` も同じファイルへ加える(repositoryに含めないlocalのlintで、未commitの変更だけを見る)。関係するテストが無ければ、lintと型チェックだけでよい。失敗したら直し、範囲内で直せなければ重い種類へ切り替える
5. 新しい振る舞いを足したときは、アプリを1回動かして、その振る舞いを依頼の例どおりに観察する。`.mjun/verify/README.md` があれば、その手順で起動と操作をする。無ければ、READMEなどに書かれた起動方法で動かす。テストが通っても、実物では動かないことがあるからである
6. `zsh <skill-dir>/../mjun-implement/scripts/check_internal_ids.sh diff HEAD` を実行する。repositoryに `.mjun/` のパスやtask IDのような内部の識別子を残さないためである
7. 差分を読み直す。依頼したことだけが変わっているか、関係の無い変更や消し忘れが無いか、既存の振る舞いが変わっていないかを見る。既存の振る舞いが変わっていれば、重い種類へ切り替える
8. `git-commit` skillで、自分の変更だけをcommitする。commitの本文には、決めたことと、直した規約違反を書く。PRを作る場合は、続けて `github-pr-create` skillを呼び(sourceがIssueならその番号を `spec` として渡す)。作業したworktreeとbranchは残し、結果に絶対パスとbranch名を添える
9. 結果の報告に、決めたことを1行ずつ並べる。人間はここで、agentが決めたことを確かめ、違えば直しを依頼する

## 重い種類へ切り替える合図

- 直してみると、既存の振る舞いを変える必要がある、または既存の振る舞いの誤りを直していると分かった
- 依頼で指定されていない、人間の決めるべき点が新しく出てきた
- 変更が複数のmoduleに広がる、または永続化するデータの形式を変える必要が出た
