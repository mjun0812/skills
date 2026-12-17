# Validation and Delivery

実行可能なtaskが尽きた後の手順: Phase 3.2 (レビューと実物の確認)、Phase 4 (commitとPR作成・merge)、Phase 5 (結果の表示)、Phase 6 (worktreeクリーンアップ)。

全taskがdoneのときだけPhase 3.2〜4を行う。doneでないtaskが残るなら、briefをactiveのまま `PARTIAL` としてPhase 5へ進む。

親の検査はすべて `run_checks.sh` で行うので、内容が変わっていなければ、後の手順に同じコマンドを渡しても成功済みのものは省かれる。

## Phase 3.2: レビューと実物の確認

branch全体を、reviewerとverifierが並行して1回ずつ確かめ、指摘をまとめて直す。もう1周するのは、利用者から見た動作の誤りがあったときだけである。書き方や検査の不足は、まとめて直して親の検査で終える。

1. 親が、TEST / LINT / BUILD全体と `SMOKE_COMMANDS`、全taskの `CHECK_COMMANDS` を `run_checks.sh` (`<name>` は `feature`) で、機械的な確認を `check_mechanical.sh <worktree> <base-branch> --out <run-dir>/feature/mechanical.md` で実行する。失敗があれば、その変更をしたtaskのimplementerを継続して直させ、通ってからcommitして手順2へ進む。同じ項目で2回戻しても残るなら、Phase 3.1'のdebuggerへ進む
2. Phase 2でverify-authorを起動していれば、その完了を待ち、今回作った検証用のdetached worktreeを `git worktree remove <worktree-path>-verify` で削除する。未commit変更などで削除できなければパスと理由を報告する。作れなかったとき(build・起動ができない、手順を通しで動かせない)は、原因をPhase 5で示し、検証手順なしで続ける
3. reviewerとverifierを、並行して新しく起動する。implementerとして起動したSubAgentは使い回さない。実装した本人は、自分が作るつもりだったものを確かめるからである
   - reviewerには `<run-dir>/feature/brief.md` を書いて渡す。中身は、全taskのAcceptance CriteriaとBoundary、関係するdecision、全taskの `CHECK_COMMANDS` / `CHECK_FILES` (採用済みのものを変えていれば、変更前後と理由)、review-onlyのtask、既知のflakyテスト、implementerのStatus Report (参照用) である。起動promptの本文には、手順1の `summary.md` と `mechanical.md` のパス、`ROUND: 1` を書く
   - verifierには `<run-dir>/feature/verify.md` を書いて渡す。中身は次のとおり
     - 完了条件の一覧。taskキューのAcceptance Criteriaで、briefなら `完了条件` である
     - メインrepositoryに `.mjun/verify/README.md` があれば、そのパス。無ければ、無いことを書く
     - 一時データの置き場所 `<run-dir>/verifier/`
     - 証拠の置き場所 `<repo-root>/.mjun/evidence/<branch-name>/`。`<run-dir>` と違って片付けで消さないのは、人間がPR作成などの後にこの証拠で確かめるためである
     - 全taskの `CHECK_COMMANDS`。確かめ方の手がかりとして渡すもので、これが通ることは証明として扱わせない
4. 両方の報告がそろってから、`## Review Verdict` と `## Verification Report` をパースする。片方の報告だけで直し始めると、もう片方が確かめている内容が変わるからである
   - 親は、`AC_RESULTS` と `RESULTS` が全完了条件を覆っていることと、`PASS` の証拠に挙げられたファイルが実在することを確かめる。`AC_RESULTS` に足りない完了条件は、1回だけ再要求する。`RESULTS` に無い完了条件と、証拠のファイルが無い `PASS` は、`INCONCLUSIVE` として扱う。`git status --porcelain` が空でなければ、verifierが `LEFTOVER_FILES` に挙げた検証で生じたファイルを、親が消す
   - `FINDINGS`、`FAIL`、`FIXES` のどれも無ければ、手順6へ進む
   - どれかがあれば、すべてを1回にまとめてimplementerに渡す。該当するtaskのimplementerを継続し、複数のtaskにまたがるか継続できないときは新しく起動して、`<run-dir>/feature/brief.md` と前回の方針の要約1行も渡す。報告はPhase 3.1の手順2と同じく親が確かめ、手順1のコマンドと機械的な確認を通してcommitする
   - `FINDINGS` も `FAIL` も無く `FIXES` だけなら、commitする前に、親が `git diff` で、直した箇所が `FIXES` の範囲に収まっていることと、`REWORK` の `振る舞いの変更` が `none` であることを確かめて、手順6へ進む。reviewerもverifierも起動し直さない。範囲を超えていれば超えた分を戻させ、振る舞いが変わっていれば手順5へ進む
5. 動作を直したときは、直した差分だけを確かめる。起動済みのreviewerとverifierを継続し(継続できなければ新しく起動して、前回の報告を渡す)、並行して動かす
   - reviewerには、直す前のcommit、前回の `FINDINGS` と `FAIL`、implementerの `REWORK`、新しい検査結果のパス、`ROUND` を渡す
   - verifierには、前回 `FAIL` だった完了条件と、`REWORK` の `振る舞いの変更` に挙がった完了条件だけを渡す。前回 `PASS` の残りは、その判定を使う
   - `FINDINGS` か `FAIL` が残れば、手順4と同じくまとめて直させ、もう一度この手順を行う。差し戻しは合わせて2周までとし、その後も残ればPhase 3.1'のdebuggerへ進む。前回と同じ指摘や失敗が繰り返されたとき、指摘が検査やcontractの誤りを示すときは、2周を待たずにdebuggerへ進む。それでも収束しなければ中止し、残った動作の誤りを示す
6. 判定する
   - 検証コマンドと機械的な確認がすべて成功し、動作の誤りが残っておらず、全完了条件が `PASS` → `GO`
   - 他は `GO` と同じだが、`INCONCLUSIVE` の完了条件がある、またはreview-onlyのtaskがある → `MANUAL_VERIFY_REQUIRED`。`INCONCLUSIVE` は、verifierが実物で確かめられなかったことを表し、通ったことを表さない。止まらずにPhase 4へ進み、Phase 5の報告とPR本文の検証結果に、人間が確かめることと証拠を示す
   - 収束せずに中止した → `NO-GO`

Run Logの `feature:` 行に、`review=<周回数>`、`reject=`、`fixes=<件数>`、`verify=PASS <n>, FAIL <n>, INCONCLUSIVE <n>` (最後の判定)、`validation=<GO | MANUAL_VERIFY_REQUIRED | NO-GO>` を残す。

判定が `GO` か `MANUAL_VERIFY_REQUIRED` で、`.mjun/verify/README.md` があれば、親が今回の機能を機能マップへ足す。verifierが `PASS` とした完了条件のうちユーザーから見える振る舞いを、[機能ファイルの形](../../mjun-verify/templates/feature.md)で `.mjun/verify/features/<feature>.md` に書き、`features/README.md` の索引に足す。同じ機能のファイルが既にあれば、その小機能と操作を直す。書くのは、verifierが実際に行った操作、観察した結果、残した証拠だけである。

### 規約の指摘をlintにする

`FIXES` に、規約を引用した指摘で、この変更に限らず起こり、コードの形(構文、名前、行)を見れば判定できるものがあれば、候補として貯める。`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh list <repo-root>` で同じ種類のkeyがあるかを見てから、`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh add <repo-root> <key> <引用された規約> <file:line> <指摘の1行>` で足す。`<repo-root>` はメインrepositoryである。`<key>` は種類を表すkebab-caseの名前で、同じ種類には既存のkeyを使う。件数はkeyごとに数えるからである。1回の指摘から作ると例外の多いlintが増えるので、2回たまるまでは貯めるだけにする。

`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh list <repo-root> 2` に出力があれば、lint-authorを新しく起動し、完了を待たずにPhase 4へ進む。起動promptには、`<skill-dir>/../mjun-rule-lint/SKILL.md` の絶対パスを読んで `--auto` で従うこと、作業ディレクトリをメインrepositoryのrootにすること、一時ファイルの置き場所 `<run-dir>/lint-author/` を書く。結果はPhase 5で合流させる。

## Phase 4: commitとPR作成・merge (git-commit / github-pr-create に連結)

作業ディレクトリをworktreeの絶対パスに切り替えて行う。commit messageやPR本文に、`.mjun/` 配下のパス、briefなどの内部文書、作業の内部の識別子を含めない。外へ見せるsourceの参照はGitHub Issue番号だけである。選ばれたところまでだけを行う。選ばれていないmergeやpushは、ユーザーが判断を保留したものを勝手に進めることになる。

1. `git-commit` skillで、Phase 3のtask commitに含まれない残りの変更 (最終検証での修正など) をcommitする。残りが無ければ省く。commitしたらID検査を `log HEAD~1..HEAD` で実行し、検出されたら `git commit --amend` で直す
2. baseへ再同期する。worktreeを作った後に、並行する他の作業の成果がmergeされている場合に備える。`--no-pr` と `--merge` でも行う
   - `git fetch` で `<base-branch>` を最新にし、作業branchをその上へ `git rebase` する。remoteが無ければfetchを省いてlocalの `<base-branch>` を使う。remoteに同名branchが既にあれば、rebaseではなく `git merge` で取り込む
   - conflictが出たら自動で解決せず中止し、worktreeとbranchを残して衝突ファイルを報告する
   - 再同期後、Phase 3.2の手順1と同じコマンド一式を `run_checks.sh` (`<name>` は `base-sync`) で実行する。失敗があれば、implementerに直させ、同じコマンドを通してから `git-commit` skillでcommitする。production codeの振る舞いを変えて直したときだけ、Phase 3.2の手順5で、直した差分を確かめる。収束しなければ中止し、worktreeとbranchを残して報告する
   - Run Logの `feature:` 行に `base-sync=<CLEAN | FIXED | CONFLICT>` を足す
3. branch全体にID検査を `diff <base-branch>` と `log <base-branch>..HEAD` で実行する。コードの検出は直して `git-commit` skillでcommitし、commit messageの検出は該当commitを書き直す (pushしていないcommitに限る。push済みなら報告に残す)
4. `--no-pr`: ここで終え、Phase 5へ進む。base branchへのmergeはしない
5. `--merge`: lint-authorが動いていれば、先に完了を待つ。lint-authorはメインrepositoryのworking treeで既存の違反を数えるので、mergeで動かすとぶつかるからである。次に、メインrepositoryのworking treeが `<base-branch>` をcheckoutしていて未commit変更が無いことを確かめ、そこで `git merge --ff-only <branch-name>` を実行する。条件を満たさない、またはfast-forwardできなければmergeせず、worktreeとbranchを残して報告する。pushはしない。Phase 5へ進む
6. `--pr`: `github-pr-create` skillでPRを作る。push、PRのタイトルと本文、PR作成は連結先skillが行うので、手順を再実装しない
   - Phase 1で決めた出力言語を `language` として渡す
   - verifierが `.mjun/evidence/<branch-name>/` に残した画像があれば、パスと、画像ごとの完了条件を渡し、検証結果の節に添付させる。verifierの `PASS` のコマンドと出力は、PR本文の検証の根拠として渡す
   - briefが `Source: #N` を持つなら、そのIssue番号を `spec` 引数として渡す(PR本文の `Closes #N` になる)。briefは内部文書なので、PR本文では触れない
7. `--pr` の結果を確かめる。`gh pr view <url> --json url,state` でURLと状態を見る。`Source: #N` を持つbriefでは本文に `Closes #N` があることを確かめ、無ければ `gh pr edit --body-file` で足す。PRのタイトルと本文 (`gh pr view <url> --json title,body`) にID検査を `text` で実行し、検出されたら `gh pr edit` で直す。PR作成に失敗したら、worktreeを片付けずにエラーを伝えて中止する
8. 選ばれたところまで進め終えたら (`--pr` はPR作成の成功後、`--no-pr` はcommitの完了後、`--merge` はmergeの成功後)、briefを起点にした場合は、briefの `status` を `done` にする。以降、このbriefはIssue番号からの逆引きの対象から外れる

## Phase 5: 結果の表示

結果を示す前に、lint-authorを起動していれば、その完了を待つ。

結果は、次の形を埋めたものとして示す。見出し、項目の名前と順序はこのままにし、値の無い項目は「なし」と書く。各項目に書く内容は、形の後の一覧に従う。

```markdown
## 実装結果

- Outcome:
- Source:
- Branch:
- PR:
- 変更概要:
- task進捗:
- Checks:
- AC coverage:
- Validation:
- Base sync:
- Run Log:
- Blocked Tasks:
- Follow-ups:
- Lint:
- model指定:
```

各項目に書く内容は、次のとおりである。

- Outcome: `COMPLETE` / `PARTIAL`
- Source: Issue番号とタイトル / sourceのパス
- Branch: 作成したbranch名
- PR: PRのURL。`--no-pr` なら「PRなし。成果はbranch `<name>` にある」、`--merge` なら「PRなし。`<base-branch>` へfast-forward merge済み」、`PARTIAL` なら「未作成。完了taskのcommitはbranch `<name>` にある」
- 変更概要: ファイル数、追加/削除行数 (`git diff --stat <base>..HEAD`)
- task進捗: 完了task数と全task数
- Checks: taskごとの検査数と結果。review-onlyのtaskがあれば、そのtask IDと自動検査で覆えなかった理由
- AC coverage: verifierの判定ごとの件数(PASS / FAIL / INCONCLUSIVE)と、完了条件ごとの判定と証拠(コマンドと出力、または証拠のファイル)
- Validation: Phase 3.2の判定(GO / MANUAL_VERIFY_REQUIRED。`PARTIAL` では「未実施」)。`INCONCLUSIVE` の完了条件は、verifierが確かめられなかった理由と、手動で確かめる手順を示す。review-onlyのtaskは、人間が確かめることを1行ずつ、画像があればそのパスと一緒に示す。Phase 2で検証手順を作ったときはそのことを、作れなかったときは原因を1行で示す。機能マップへ書いた機能ファイルのパスも示す
- Base sync: CLEAN / FIXED (修正内容) / CONFLICT (衝突ファイル) (`PARTIAL` では「未実施」)
- Run Log: レビューの周回数、差し戻しの要約、まとめて直した件数
- Blocked Tasks: task IDとタイトル、直接原因、再開条件、これに依存して未実行のtask。無ければ「なし」
- Follow-ups: 今回の範囲では扱わず、後で取り組む価値のあるもの。contractが別の作業に回すと書いたもの、implementerの `CONCERNS` (範囲外の同じ誤りなど)、reviewerとverifierの `NOTES` を1行ずつ並べる。contractが触らないと決めたもの (変えてはいけない振る舞いなど) は含めない。無ければ「なし」
- Lint: lint-authorが作ったlint(ruleかscriptのパス、severity、出典の規約)と、lintにしなかった候補とその理由。lint-authorを起動しなかったときは「なし」
- model指定: modelやeffortを指定できなかったroleと、その旨。すべて指定できたときは「なし」

Follow-upsは報告に並べるだけにし、Issueにするかは聞かない。

## Phase 6: worktreeクリーンアップ

成果を失わずに、この実行で作ったものだけを片付ける。Phase 2で起動場所のworktreeを採用した場合は、結果にかかわらずworktreeとlocal branchを削除しない (用意した呼び出し元が片付ける)。以下は、この実行でworktreeを作成した場合である。

実装用worktreeを削除する場合は、メインrepositoryからworktreeだけを削除する。成功した場合だけ、以下の条件でbranchを削除する。失敗したら強制せず、パスとbranch名を報告する。

- `--pr` で成功: PR headとlocal HEADが一致することを確認してからworktreeを削除し、`git branch -D <branch-name>` でlocal branchを削除する。不一致なら両方を残す
- `--no-pr` で成功: worktreeだけを削除し、local branchは残す。merge / pushの判断はユーザーに委ねる
- `--merge` で成功: worktreeを削除し、merge済みのlocal branchを `git branch -d <branch-name>` で削除する
- PR作成の失敗、`--merge` でmergeできなかった、Phase 4の再同期でconflictした、または再検査が収束しなかった: worktreeとlocal branchを残して報告する (手で直す余地を残す)
- `PARTIAL`: task隔離の後にworktreeがcleanなら、worktreeだけを削除してlocal branchは残す。変更の所有を特定できずcleanにできなければ、worktreeとbranchを残して警告する
- Phase 2〜5でエラー、中止、一時停止: worktreeとbranchを残して報告する
- Phase 2で作ったverify-author用のworktree(`<worktree-path>-verify`)が残っていれば、verify-authorの終了を待ち、Phase 3.2と同じ手順で片付ける
- `COMPLETE` なら `<run-dir>` を削除する。それ以外は、検査のログを後で調べられるように残す。`.mjun/evidence/<branch-name>/` は、どの場合も削除しない
- 片付けに失敗したら、ユーザーに警告する
