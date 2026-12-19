# Validation and Delivery

実装の後の手順: Phase 3.2 (レビューと実物の確認)、Phase 4 (commitとPR作成・merge)、Phase 5 (結果の表示)、Phase 6 (worktreeクリーンアップ)。

## Phase 3.2: レビューと実物の確認

全完了条件の実装がcommitされた後に、親がbranch全体を1回レビューし、指摘をまとめて直させる。完了条件ごとの検査は全検査が通しているので、親は、その検査では見つかりにくいものに時間を使う。完了条件の例に出てこない入力や状態、変更前にできていたことの回帰、検査だけを通す実装、範囲の外の変更である。もう1周するのは、利用者から見た動作の誤りがあったときだけである。書き方や検査の不足は、まとめて直して親の検査で終える。

1. Phase 2でverify-authorを起動していれば、その完了を待ち、今回作った検証用のdetached worktreeを`git worktree remove <worktree-path>-verify`で削除する。未commit変更などで削除できなければパスと理由を報告する。作れなかったとき(build・起動ができない、手順を通しで動かせない)は、原因をPhase 5で示し、検証手順なしで続ける
2. `git diff <base-branch>...HEAD`を読み、指摘を下の「指摘の分け方」で分ける。briefなら、`<run-dir>/kind-<kind>.md`の「レビュー」の節も読む。変更した処理を使う箇所は、差分の外からも検索して読む
3. 画面(GUI、TUI、Webの画面)の表示や操作を述べる完了条件のうち、検査が実物の画面を操作していないものを挙げる。review-onlyの完了条件と、画面を持たない部品だけを呼ぶテスト(表示用のデータを作る関数の単体テスト、偽の環境で動かすテストなど)で確かめている完了条件が、これに当たる。1件でもあれば、verifierを新しく起動し、完了を待たずに手順4へ進む。verifierには`<run-dir>/verify.md`を渡し、起動promptの本文に、確かめる完了条件の番号を書く。挙がらなければ起動しない。検査が実物の画面を操作している完了条件をverifierが確かめ直しても、同じものを見るだけになる。証拠の置き場所`<repo-root>/.mjun/evidence/<branch-name>/`を、`<run-dir>`と違って片付けで消さないのは、人間がPR作成などの後にこの証拠で確かめるためである
4. 実物を、ユーザーと同じ操作で試す。完了条件を1件ずつ確かめ直すことはせず、差分を読んで崩れそうだと見た入力を選ぶ。完了条件が述べていない入力、境界の値、不正な入力、操作の順序、変更前からある機能である。`.mjun/verify/README.md`があれば、その起動と操作の手順に従う。試したコマンドと出力は`<repo-root>/.mjun/evidence/<branch-name>/review.log`に残す
   - ユーザーが実際に通る操作で試す。内部の関数を直接呼ぶ、画面の要素をscriptから操作する、保存データを直接書き換える、といった近道で置き換えない。近道では、focusの移動のような、実際の操作に伴う出来事が起きない
   - 差分を読んで持った疑いは、試してから判定する。試さずに`FINDINGS`に挙げない。試さずに見送ることもしない。「起こる可能性がある」と報告に残すだけにするのは、見送りと同じである
   - 入力や状態によって結果が変わる処理は、手で選んだ数件ではなく、組み合わせで試す。入力と状態を部品(値の種類、画面やデータの状態、操作の順序、失敗する時点など)に分け、その組み合わせをscriptで作って実行し、結果が隣の組み合わせと食い違うものを読む。手で選んだ入力には、見落としている入力が入らない。変更前からある処理なら、変更前の版(base)でも同じ組み合わせを実行して出力を比べ、違いのうち完了条件が求めていないものを読む。baseは`<run-dir>/review/`に`git archive`で取り出す
   - worktreeのファイルは変更しない
5. verifierを起動していれば、報告を待つ。`zsh <skill-dir>/scripts/check_verification.sh <worktree> <run-dir> <渡した番号をコンマで区切ったもの>`で、結果を渡した完了条件と照らす。scriptが挙げた、結果の無い完了条件と、証拠のファイルが無い`PASS`は、`INCONCLUSIVE`として扱う。worktreeに残った未commitのファイルが挙がれば、verifierが`LEFTOVER_FILES`に挙げた検証で生じたファイルを、親が消す
6. `FINDINGS`、verifierの`FAIL`、`FIXES`のどれも無ければ、手順8へ進む。どれかがあれば、すべてを1回にまとめて、最後に実装したimplementerに渡す。動作の誤りには、入力か操作と、誤った結果を添える。報告はPhase 3.1の手順2と同じく親が確かめ、全検査(`<name>`は`review`)を通してcommitする
   - `FINDINGS`も`FAIL`も無く`FIXES`だけなら、commitする前に、親が`git diff`で、直した箇所が`FIXES`の範囲に収まっていることと、`REWORK`の`振る舞いの変更`が`none`であることを確かめて、手順8へ進む。範囲を超えていれば超えた分を戻させ、振る舞いが変わっていれば手順7へ進む
7. 動作を直したときは、直した差分だけを確かめる。親は`git diff <直す前のcommit>..HEAD`を読み、失敗した入力をもう一度試す。確かめるのは、示した入力だけでなく原因から直ったことと、直した差分が新しい動作の誤りを生んでいないことである。verifierを起動していれば継続し(継続できなければ新しく起動して、前回の報告を渡す)、渡した完了条件のうち、前回`FAIL`だったものと、`REWORK`の`振る舞いの変更`に挙がったものだけを確かめ直させる。verifierは結果のファイルのその行だけを書き直すので、前回`PASS`の残りは、その判定を使う
   - `FINDINGS`か`FAIL`が残れば、手順6と同じくまとめて直させ、もう一度この手順を行う。差し戻しは合わせて2周までとし、その後も残ればPhase 3.1'のdebuggerへ進む。前回と同じ指摘や失敗が繰り返されたとき、指摘が検査やcontractの誤りを示すときは、2周を待たずにdebuggerへ進む。それでも収束しなければ中止し、残った動作の誤りを示す
8. 判定する
   - 全検査が成功し、動作の誤りが残っておらず、verifierに渡した完了条件がすべて`PASS` → `GO`
   - 他は`GO`と同じだが、`INCONCLUSIVE`の完了条件がある、またはreview-onlyの完了条件がある(verifierが`PASS`としたものを含む) → `MANUAL_VERIFY_REQUIRED`。`INCONCLUSIVE`は、verifierが実物で確かめられなかったことを表し、通ったことを表さない。止まらずにPhase 4へ進み、Phase 5の報告とPR本文の検証結果に、人間が確かめることと証拠を示す
   - 収束せずに中止した → `NO-GO`

Run Logの`feature:`行に、`review=<周回数>`、`reject=`、`fixes=<件数>`、`verify=self <試した入力の件数>`、`validation=<GO | MANUAL_VERIFY_REQUIRED | NO-GO>`を残す。verifierを起動したときは、`verifier=PASS <n>, FAIL <n>, INCONCLUSIVE <n>` (最後の判定)を足す。

判定が`GO`か`MANUAL_VERIFY_REQUIRED`で、`.mjun/verify/README.md`があれば、親が今回の機能を機能マップへ足す。ユーザーから見える振る舞いを、[機能ファイルの形](../../mjun-verify/templates/feature.md)で`.mjun/verify/features/<feature>.md`に書き、`features/README.md`の索引に足す。同じ機能のファイルが既にあれば、その小機能と操作を直す。書くのは、実物を操作して確かめたものだけである。検査のうち実物を操作するコマンド、`review.log`にある操作、verifierの結果のファイルと証拠が、これに当たる。

### 指摘の分け方

指摘は、直さないと何が起きるかで分ける。差し戻しは実装と確認をもう1周させるので、動作の誤りだけに使う。

- **FINDINGS** (差し戻す): 利用者から見た動作が誤るもの。具体的な入力か操作と、そのときの誤った結果を示す。証拠は、(a)実行したコマンドと出力、または(b) `file:line`と、それが反する完了条件・decision・範囲の引用とする。(b)を使うのは、実物で試せないものだけである。次のどれかに当たる
  - 完了条件を満たさない。完了条件が述べる条件や分岐の一部だけを満たす場合を含む
  - 変更前にできていたことが壊れている
  - 実装が本物でない(mock、stub、placeholder、テストのときだけ真になる条件、fixtureの値の直書き)
  - contractの範囲の外、またはdecisionに反する変更がある。頼まれていない振る舞いの追加を含む
  - ハードコードされた認証情報がある
- **FIXES** (差し戻さずに直させる): 動作は正しいが、直す場所と直し方が1つに決まるもの。直した後のレビューはしないので、`file:line`と直した後の形を示す。次の3つだけを挙げる
  - 検査が、完了条件の条件や分岐を確かめていない
  - repositoryの規約の文書(`AGENTS.md`、`CLAUDE.md`など)に書かれた決まりに反している。決まりの文を引用する
  - 足した文書やコメントの内容が事実と違う。briefや設計docを文書として指す記述を含む

範囲の外で見つけた不具合と、人間が決めることは、指摘にせず、Phase 5のFollow-upsに残す。どれにも当たらないものは取り上げない。引用できる決まりの無い表記の好み、周りとの不揃い、名前や構造の良し悪しがこれに当たる。直させれば、その時間に見合わないからである。

### 規約の指摘をlintにする

`FIXES` に、規約を引用した指摘で、この変更に限らず起こり、コードの形(構文、名前、行)を見れば判定できるものがあれば、候補として貯める。`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh list <repo-root>` で同じ種類のkeyがあるかを見てから、`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh add <repo-root> <key> <引用された規約> <file:line> <指摘の1行>` で足す。`<repo-root>` はメインrepositoryである。`<key>` は種類を表すkebab-caseの名前で、同じ種類には既存のkeyを使う。件数はkeyごとに数えるからである。1回の指摘から作ると例外の多いlintが増えるので、2回たまるまでは貯めるだけにする。

`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh list <repo-root> 2` に出力があれば、lint-authorを新しく起動し、完了を待たずにPhase 4へ進む。起動promptには、`<skill-dir>/../mjun-rule-lint/SKILL.md` の絶対パスを読んで `--auto` で従うこと、作業ディレクトリをメインrepositoryのrootにすること、一時ファイルの置き場所 `<run-dir>/lint-author/` を書く。結果はPhase 5で合流させる。

## Phase 4: commitとPR作成・merge (git-commit / github-pr-create に連結)

作業ディレクトリをworktreeの絶対パスに切り替えて行う。外へ見せるsourceの参照はGitHub Issue番号だけである。選ばれたところまでだけを行う。選ばれていないmergeやpushは、ユーザーが判断を保留したものを勝手に進めることになる。

1. `git-commit` skillで、Phase 3のcommitに含まれない残りの変更をcommitする。残りが無ければ省く。commitしたらID検査を`log HEAD~1..HEAD`で実行し、検出されたら`git commit --amend`で直す
2. baseへ再同期する。worktreeを作った後に、並行する他の作業の成果がmergeされている場合に備える。`--no-pr` と `--merge` でも行う
   - `git fetch` で `<base-branch>` を最新にし、作業branchをその上へ `git rebase` する。remoteが無ければfetchを省いてlocalの `<base-branch>` を使う。remoteに同名branchが既にあれば、rebaseではなく `git merge` で取り込む
   - conflictが出たら自動で解決せず中止し、worktreeとbranchを残して衝突ファイルを報告する
   - 再同期後、全検査(`<name>`は`base-sync`)を実行する。失敗があれば、implementerに直させ、全検査を通してから`git-commit` skillでcommitする。production codeの振る舞いを変えて直したときだけ、Phase 3.2の手順7で、直した差分を確かめる。収束しなければ中止し、worktreeとbranchを残して報告する
   - Run Logの `feature:` 行に `base-sync=<CLEAN | FIXED | CONFLICT>` を足す
3. branch全体にID検査を `diff <base-branch>` と `log <base-branch>..HEAD` で実行する。コードの検出は直して `git-commit` skillでcommitし、commit messageの検出は該当commitを書き直す (pushしていないcommitに限る。push済みなら報告に残す)
4. `--no-pr`: ここで終え、Phase 5へ進む。base branchへのmergeはしない
5. `--merge`: lint-authorが動いていれば、先に完了を待つ。lint-authorはメインrepositoryのworking treeで既存の違反を数えるので、mergeで動かすとぶつかるからである。次に、メインrepositoryのworking treeが `<base-branch>` をcheckoutしていて未commit変更が無いことを確かめ、そこで `git merge --ff-only <branch-name>` を実行する。条件を満たさない、またはfast-forwardできなければmergeせず、worktreeとbranchを残して報告する。pushはしない。Phase 5へ進む
6. `--pr`: `github-pr-create` skillでPRを作る。push、PRのタイトルと本文、PR作成は連結先skillが行うので、手順を再実装しない
   - Phase 1で決めた出力言語を `language` として渡す
   - 親が試したコマンドと出力(`review.log`)を、PR本文の検証の根拠として渡す。verifierを起動したときは、結果のファイルの`PASS`の行と証拠も渡す。verifierが`.mjun/evidence/<branch-name>/`に残した画像があれば、パスと、画像ごとの完了条件を渡し、検証結果の節に添付させる
   - briefが`Source: #N`を持つなら、そのIssue番号を`spec`引数として渡す(PR本文の`Closes #N`になる)
7. `--pr` の結果を確かめる。`gh pr view <url> --json url,state` でURLと状態を見る。`Source: #N` を持つbriefでは本文に `Closes #N` があることを確かめ、無ければ `gh pr edit --body-file` で足す。PRのタイトルと本文 (`gh pr view <url> --json title,body`) にID検査を `text` で実行し、検出されたら `gh pr edit` で直す。PR作成に失敗したら、worktreeを片付けずにエラーを伝えて中止する
8. 選ばれたところまで進め終えたら (`--pr` はPR作成の成功後、`--no-pr` はcommitの完了後、`--merge` はmergeの成功後)、briefを起点にした場合は、briefの `status` を `done` にする。以降、このbriefはIssue番号からの逆引きの対象から外れる

## Phase 5: 結果の表示

結果を示す前に、lint-authorを起動していれば、その完了を待つ。

結果は、次の形を埋めたものとして示す。見出し、項目の名前と順序はこのままにし、値の無い項目は「なし」と書く。

```markdown
## 実装結果

- Outcome:
- Source:
- Branch:
- PR:
- 変更概要:
- Checks:
- AC coverage:
- Validation:
- Base sync:
- Run Log:
- 未達の完了条件:
- Follow-ups:
- Lint:
- model指定:
```

各項目に書く内容は、次のとおりである。

- Outcome: `COMPLETE` / `PARTIAL`
- Source: Issue番号とタイトル / sourceのパス
- Branch: 作成したbranch名
- PR: PRのURL。`--no-pr`なら「PRなし。成果はbranch `<name>`にある」、`--merge`なら「PRなし。`<base-branch>`へfast-forward merge済み」、`PARTIAL`なら「未作成。満たした完了条件までのcommitはbranch `<name>`にある」
- 変更概要: ファイル数、追加/削除行数 (`git diff --stat <base>..HEAD`)
- Checks: 検査の数と結果。review-onlyの完了条件があれば、その番号と自動検査で覆えなかった理由
- AC coverage: 検査のある完了条件の件数、親が実物で試した入力の件数と`review.log`のパス。verifierを起動したときは、判定ごとの件数(PASS / FAIL / INCONCLUSIVE)、`PASS`でない完了条件の番号と判定と理由、結果のファイルのパス
- Validation: Phase 3.2の判定(GO / MANUAL_VERIFY_REQUIRED。`PARTIAL`では「未実施」)。`INCONCLUSIVE`の完了条件は、verifierが確かめられなかった理由と、手動で確かめる手順を示す。review-onlyの完了条件は、人間が確かめることを1行ずつ、画像があればそのパスと一緒に示す。Phase 2で検証手順を作ったときはそのことを、作れなかったときは原因を1行で示す。機能マップへ書いた機能ファイルのパスも示す
- Base sync: CLEAN / FIXED (修正内容) / CONFLICT (衝突ファイル) (`PARTIAL` では「未実施」)
- Run Log: 引き継ぎの回数、レビューの周回数、差し戻しの要約、まとめて直した件数
- 未達の完了条件: 番号と完了条件、直接原因、再開条件
- Follow-ups: 今回の範囲では扱わず、後で取り組む価値のあるもの。contractが別の作業に回すと書いたもの、implementerの`CONCERNS` (範囲外の同じ誤りなど)、親がレビューで見つけた範囲の外の不具合と人間が決めること、verifierの`NOTES`を1行ずつ並べる。contractが触らないと決めたもの(変えてはいけない振る舞いなど)は含めない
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
- `PARTIAL`: 未commitの変更が無ければ、worktreeだけを削除してlocal branchは残す。残っていれば、worktreeとbranchを残して警告する
- Phase 2〜5でエラー、中止、一時停止: worktreeとbranchを残して報告する
- Phase 2で作ったverify-author用のworktree(`<worktree-path>-verify`)が残っていれば、verify-authorの終了を待ち、Phase 3.2と同じ手順で片付ける
- `COMPLETE` なら `<run-dir>` を削除する。それ以外は、検査のログを後で調べられるように残す。`.mjun/evidence/<branch-name>/` は、どの場合も削除しない
- 片付けに失敗したら、ユーザーに警告する
