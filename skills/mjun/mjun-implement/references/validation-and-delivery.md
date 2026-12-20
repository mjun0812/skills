# Validation and Delivery

実装の後の手順: Phase 3.2 (SubAgentによるレビューと実物の確認)、Phase 4 (commitとPR作成・merge)、Phase 5 (結果の表示)、Phase 6 (worktreeクリーンアップ)。

## Phase 3.2: レビューと実物の確認

全完了条件の実装がcommitされた後に、実装に関わっていないfresh contextの`reviewer` SubAgentがbranch全体を1回レビューし、指摘を親がまとめて直す。もう1周するのは、利用者から見た動作の誤りがあったときだけである。書き方や検査の不足は、まとめて直して全検査で終える。

1. Phase 2でverify-authorを起動していれば、その完了を待ち、今回作った検証用のdetached worktreeを`git worktree remove <worktree-path>-verify`で削除する。未commit変更などで削除できなければパスと理由を報告する。作れなかったとき(build・起動ができない、手順を通しで動かせない)は、原因をPhase 5で示し、検証手順なしで続ける
2. 画面(GUI、TUI、Webの画面)の表示や操作を述べる完了条件のうち、検査が実物の画面を操作していないものを挙げる。`review-only`の完了条件と、画面を持たない部品だけを呼ぶテスト(表示用のデータを作る関数の単体テスト、偽の環境で動かすテストなど)で確かめている完了条件がこれに当たる。1件でもあれば、`verifier`を新しく起動し、完了を待たずに手順3へ進む。`verifier`には`<run-dir>/verify.md`を渡し、起動promptの本文に確かめる完了条件の番号を書く。挙がらなければ起動しない。検査が実物の画面を操作している完了条件を`verifier`が確かめ直しても、同じものを見るだけになる。証拠の置き場所`<repo-root>/.mjun/evidence/<branch-name>/`を`<run-dir>`と違って片付けで消さないのは、人間がPR作成などの後にこの証拠で確かめるためである
3. `--external-review`のときは`reviewer`を起動せず、「外のレビューを使う」の手順で別のagentにレビューを頼む。それ以外では、`reviewer`を新しく起動する。起動promptには共通の形式に加えて次を書く
   - `ROUND: 1`
   - 全検査の要約(`<run-dir>/checks/implement/summary.md`)と機械的な確認(`<run-dir>/mechanical.md`)のパス
4. `reviewer` (または外のレビュー)と、起動していれば`verifier`の完了を待つ
   - `reviewer`の`## Review Verdict`から`VERDICT`・`INPUTS_TRIED`・`FINDINGS`・`REMEDIATION`・`FIXES`・`NOTES`・`LEFTOVER_FILES`をパースする。`LEFTOVER_FILES`に検証で生じたファイルがあれば親が消す
   - `verifier`を起動していれば、`zsh <skill-dir>/scripts/check_verification.sh <worktree> <run-dir> <渡した番号をコンマで区切ったもの>`で結果を照らす。scriptが挙げた結果の無い完了条件と証拠のファイルが無い`PASS`は`INCONCLUSIVE`として扱う。worktreeに残った未commitのファイルが挙がれば、`verifier`が`LEFTOVER_FILES`に挙げた検証で生じたファイルを親が消す
5. `FINDINGS`、`verifier`の`FAIL`、`FIXES`のどれも無ければ手順8へ進む
6. 指摘があれば、親がすべてを1回にまとめて直接修正する。直す前のHEADのcommit (`git rev-parse HEAD`)を控えておく
   - **`FINDINGS`と`verifier`の`FAIL`** (動作の誤り): 示された入力は見つかった例にすぎない。例だけを直すと、同じ原因の別の入力が次の周回で見つかる。コードを変える前に1と2を決め、直した後に3を行う
     1. **崩れた前提**: 実装が何を当然としていたから誤ったのかを1文で特定する
     2. **方針**: その前提を捨てる形に直す。条件や状態を足して前提を守るのは、足した後に前提が必ず成り立つとコードから示せるときだけにする。示せなければ前の実装を戻して書き直す。同じ判定を2か所で行っているなら1か所で決める形にする
     3. **入力の総当たり**: 誤った入力を要素(行の種類、入れ子、操作の順序、失敗する時点など)に分け、その組み合わせをscriptで作って変更前の版(base)と今の版の出力を比べる。違いがAcceptance Criteriaの求めるものだけになるまで直す。変更前に無い振る舞いなら組み合わせごとの期待値をcontractから決めて比べる。比較は直すたびに実行し直すので、1回が1分以内に終わるようにする(変わらない版の出力は1回だけ取って保存し、2回目からは今の版だけを実行する)
   - **`FIXES`**: 示された場所を示された形に直すだけでよい。上の1〜3は行わない。直した後はレビューされないのでproduction codeの振る舞いを変えない。直すと振る舞いが変わるものと指摘が事実と違うものは、直さずに理由を`progress.md`の`## 実装の記録`に残す。検査を直したら実装の誤りが見つかったときは実装も直し、動作を直したものとして手順7へ進む
   - 修正を終えたら、全検査(`<name>`は`review`)を通して`commit_checked.sh`でcommitする。`FINDINGS`と`FAIL`が無く`FIXES`だけで、production codeの振る舞いを変えていなければ、手順7を省いて手順8へ進む
7. 動作を直したときは、直した差分だけを確かめ直す
   - `--external-review`のときは「外のレビューを使う」の手順4に従う。それ以外では、`reviewer`を継続し(継続できなければ新しく起動して前回の`## Review Verdict`を渡す)、`ROUND`、直した差分の基準commit (`<直す前のcommit>`)、前回指摘ごとの対応(崩れた前提・方針・比べた入力の件数、`FIXES`の結果)、最新の検査要約と`mechanical.md`のパスを渡す
   - `verifier`を起動していれば継続し(継続できなければ新しく起動して前回の報告を渡す)、渡した完了条件のうち前回`FAIL`だったものと、今回の修正で振る舞いが変わりうるものだけを確かめ直させる。`verifier`は結果のファイルのその行だけを書き直すので、前回`PASS`の残りはその判定を使う
   - `reviewer`と`verifier`の完了を待ち、手順4と同じく結果をパースして`LEFTOVER_FILES`を片付ける
   - `FINDINGS`か`FAIL`が残れば、手順6と同じく親がまとめて直し、もう一度この手順を行う。差し戻しは合わせて2周までとし、その後も残ればPhase 3.1'のdebuggerへ進む。前回と同じ指摘や失敗が繰り返されたとき、指摘が検査やcontractの誤りを示すときは、2周を待たずにdebuggerへ進む。それでも収束しなければ中止し、残った動作の誤りを示す
8. 判定する
   - 全検査が成功し、動作の誤りが残っておらず、`verifier`に渡した完了条件がすべて`PASS` → `GO`
   - 他は`GO`と同じだが、`INCONCLUSIVE`の完了条件がある、または`review-only`の完了条件がある(`verifier`が`PASS`としたものを含む) → `MANUAL_VERIFY_REQUIRED`。`INCONCLUSIVE`は、`verifier`が実物で確かめられなかったことを表し、通ったことを表さない。止まらずにPhase 4へ進み、Phase 5の報告とPR本文の検証結果に、人間が確かめることと証拠を示す
   - 収束せずに中止した → `NO-GO`

Run Logの`feature:`行に、`review=<周回数>`、`reject=`、`fixes=<件数>`、`verify=reviewer <試した入力の合計件数>` (`--external-review`では`verify=external <レビューの回数>`)、`validation=<GO | MANUAL_VERIFY_REQUIRED | NO-GO>`を残す。`verifier`を起動したときは、`verifier=PASS <n>, FAIL <n>, INCONCLUSIVE <n>` (最後の判定)を足す。

判定が`GO`か`MANUAL_VERIFY_REQUIRED`で、`.mjun/verify/README.md`があれば、親が今回の機能を機能マップへ足す。ユーザーから見える振る舞いを、[機能ファイルの形](../templates/verify-feature.md)で`.mjun/verify/features/<feature>.md`に書き、`features/README.md`の索引に足す。同じ機能のファイルが既にあれば、その小機能と操作を直す。書くのは、実物を操作して確かめたものだけである。検査のうち実物を操作するコマンド、`review.log`にある操作、`verifier`の結果のファイルと証拠がこれに当たる。

### 外のレビューを使う

`--external-review`のときは、手順3で`reviewer` SubAgentを起動する代わりに、別のagentへbranch全体をレビューさせる。`mechanical.md`の「検査を弱める候補」は親が確認し、完了条件・decision上の理由なく検査を弱めていれば`FIXES`として自分で戻す。

1. 手順2を終えてから、レビューを頼む。依頼文は次の形にし、パスはすべて絶対パスで書く。頼んだときのHEADのcommit (`git rev-parse HEAD`)を控える

   ```text
   <worktree> にあるbranch <branch-name> の変更を、self-review skillでレビューしてください。引数は --base <base-branch> --spec <run-dir>/contract.md です。ファイルは変更しないでください。self-reviewが出力した結果は、要約せずに全文を報告に含めてください。
   ```

   呼び出し元の指示に、別のagentへ仕事を頼む方法が書かれていれば、その方法で頼む。書かれていなければ、依頼文をユーザーに示し、別のagentで実行した結果(ファイルのパスか本文)を待つ。どちらの場合も、結果が届くまで先へ進まない。自分のSubAgentを起動して代えない。この引数は、実装した会話の外にいるagentに読ませるためのものだからである

2. 届いた結果を、`<repo-root>/.mjun/evidence/<branch-name>/external-review-<回>.md`に写す。PR本文の検証の根拠と、人間が後で確かめるための証拠にする。結果が届かない、またはレビューできなかったと返ったときは、原因を示してユーザーに確認する。`reviewer` SubAgentを起動して代えない
3. 結果の`要修正`の指摘を`FINDINGS`として扱い、手順4〜6へ進む。contractの完了条件かdecisionが定めた振る舞いそのものを誤りとする指摘は、`FINDINGS`にせず、該当する文を理由に見送る。`参考`の指摘は直さず、Phase 5のFollow-upsに残す
4. 手順7を行うたびに、もう一度レビューを頼む。親は外のレビューの指摘ごとに`再現`のコマンドを実行して直ったことを確かめ、直した差分が新しい動作の誤りを生んでいないかは再レビューに任せる。再レビューには、直した差分と、これまでの指摘への対応だけを見せる。決着した指摘を繰り返させないためである
   - これまでの外のレビューの`要修正`の指摘を、`<run-dir>/review/prior-findings.md`に書く。指摘ごとに、要約、場所、対応(`修正済み`と直したcommit、または`見送り`と理由)を書き、前回までの分に書き足す
   - 依頼文は手順1と同じ形で、引数を`--base <前回頼んだときのHEADのcommit> --spec <run-dir>/contract.md --prior <run-dir>/review/prior-findings.md`にする
   - 結果は手順2と手順3で扱う。`要修正`が残れば、手順6〜7に従ってもう一度直す
5. 外のレビューは、最初の1回と再レビューを合わせて3回までとする。手順7の差し戻しの上限(2周)と同じである。3回目にも`要修正`が残れば、手順7に従ってdebuggerへ進み、その修正後に親が再現コマンドと全検査で確かめる。4回目は頼まない

### 規約の指摘をlintにする

`FIXES` に、規約を引用した指摘で、この変更に限らず起こり、コードの形(構文、名前、行)を見れば判定できるものがあれば、候補として貯める。`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh list <repo-root>` で同じ種類のkeyがあるかを見てから、`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh add <repo-root> <key> <引用された規約> <file:line> <指摘の1行>` で足す。`<repo-root>` はメインrepositoryである。`<key>` は種類を表すkebab-caseの名前で、同じ種類には既存のkeyを使う。件数はkeyごとに数えるからである。1回の指摘から作ると例外の多いlintが増えるので、2回たまるまでは貯めるだけにする。

`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh list <repo-root> 2` に出力があれば、lint-authorを新しく起動し、完了を待たずにPhase 4へ進む。起動promptには、`<skill-dir>/../mjun-rule-lint/SKILL.md` の絶対パスを読んで `--auto` で従うこと、作業ディレクトリをメインrepositoryのrootにすること、一時ファイルの置き場所 `<run-dir>/lint-author/` を書く。結果はPhase 5で合流させる。

## Phase 4: commitとPR作成・merge (git-commit / github-pr-create に連結)

作業ディレクトリをworktreeの絶対パスに切り替えて行う。外へ見せるsourceの参照はGitHub Issue番号だけである。選ばれたところまでだけを行う。選ばれていないmergeやpushは、ユーザーが判断を保留したものを勝手に進めることになる。

1. `git-commit` skillで、Phase 3のcommitに含まれない残りの変更をcommitする。残りが無ければ省く。commitしたらID検査を`log HEAD~1..HEAD`で実行し、検出されたら`git commit --amend`で直す
2. baseへ再同期する。worktreeを作った後に、並行する他の作業の成果がmergeされている場合に備える。`--no-pr` と `--merge` でも行う
   - `git fetch` で `<base-branch>` を最新にし、作業branchをその上へ `git rebase` する。remoteが無ければfetchを省いてlocalの `<base-branch>` を使う。remoteに同名branchが既にあれば、rebaseではなく `git merge` で取り込む
   - conflictが出たら自動で解決せず中止し、worktreeとbranchを残して衝突ファイルを報告する
   - 再同期後、全検査(`<name>`は`base-sync`)を実行する。失敗があれば親が直し、全検査を通してから`git-commit` skillでcommitする。production codeの振る舞いを変えて直したときだけ、Phase 3.2の手順7で直した差分を確かめる。収束しなければ中止し、worktreeとbranchを残して報告する
   - Run Logの `feature:` 行に `base-sync=<CLEAN | FIXED | CONFLICT>` を足す
3. branch全体にID検査を `diff <base-branch>` と `log <base-branch>..HEAD` で実行する。コードの検出は直して `git-commit` skillでcommitし、commit messageの検出は該当commitを書き直す (pushしていないcommitに限る。push済みなら報告に残す)
4. `--no-pr`: ここで終え、Phase 5へ進む。base branchへのmergeはしない
5. `--merge`: lint-authorが動いていれば、先に完了を待つ。lint-authorはメインrepositoryのworking treeで既存の違反を数えるので、mergeで動かすとぶつかるからである。次に、メインrepositoryのworking treeが `<base-branch>` をcheckoutしていて未commit変更が無いことを確かめ、そこで `git merge --ff-only <branch-name>` を実行する。条件を満たさない、またはfast-forwardできなければmergeせず、worktreeとbranchを残して報告する。pushはしない。Phase 5へ進む
6. `--pr`: `github-pr-create` skillでPRを作る。push、PRのタイトルと本文、PR作成は連結先skillが行うので、手順を再実装しない
   - Phase 1で決めた出力言語を `language` として渡す
   - `reviewer`が試したコマンドと出力(`review.log`)を、PR本文の検証の根拠として渡す。`--external-review`では、最後の外のレビューの結果(`external-review-<回>.md`)も渡す。`verifier`を起動したときは、結果のファイルの`PASS`の行と証拠も渡す。`verifier`が`.mjun/evidence/<branch-name>/`に残した画像があれば、パスと画像ごとの完了条件を渡し、検証結果の節に添付させる
   - briefが`Source: #N`を持つなら、そのIssue番号を`spec`引数として渡す(PR本文の`Closes #N`になる)
7. `--pr` の結果を確かめる。`gh pr view <url> --json url,state` でURLと状態を見る。`Source: #N` を持つbriefでは本文に `Closes #N` があることを確かめ、無ければ `gh pr edit --body-file` で足す。PRのタイトルと本文 (`gh pr view <url> --json title,body`) にID検査を `text` で実行し、検出されたら `gh pr edit` で直す。PR作成に失敗したら、worktreeを片付けずにエラーを伝えて中止する
8. 選ばれたところまで進め終えたら(`--pr`はPR作成の成功後、`--no-pr`はcommitの完了後、`--merge`はmergeの成功後)、briefを起点にした場合はbriefの`status`を`done`にする。以降、このbriefはIssue番号からの逆引きの対象から外れる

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
- Checks: 検査の数と結果。`review-only`の完了条件があれば、その番号と自動検査で覆えなかった理由
- AC coverage: 検査のある完了条件の件数、`reviewer`が実物で試した入力の件数と`review.log`のパス。`--external-review`では、外のレビューの回数、最後のVerdict、結果のファイルのパス。`verifier`を起動したときは、判定ごとの件数(PASS / FAIL / INCONCLUSIVE)、`PASS`でない完了条件の番号と判定と理由、結果のファイルのパス
- Validation: Phase 3.2の判定(GO / MANUAL_VERIFY_REQUIRED。`PARTIAL`では「未実施」)。`INCONCLUSIVE`の完了条件は、`verifier`が確かめられなかった理由と、手動で確かめる手順を示す。`review-only`の完了条件は、人間が確かめることを1行ずつ、画像があればそのパスと一緒に示す。Phase 2で検証手順を作ったときはそのことを、作れなかったときは原因を1行で示す。機能マップへ書いた機能ファイルのパスも示す
- Base sync: CLEAN / FIXED (修正内容) / CONFLICT (衝突ファイル) (`PARTIAL` では「未実施」)
- Run Log: レビューの周回数、差し戻しの要約、まとめて直した件数
- 未達の完了条件: 番号と完了条件、直接原因、再開条件
- Follow-ups: 今回の範囲では扱わず、後で取り組む価値のあるもの。contractが別の作業に回すと書いたもの、実装中に見つけた範囲外の懸念、`reviewer`の`NOTES`、`verifier`の`NOTES`、外のレビューの`参考`の指摘と見送った指摘を1行ずつ並べる。contractが触らないと決めたもの(変えてはいけない振る舞いなど)は含めない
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
