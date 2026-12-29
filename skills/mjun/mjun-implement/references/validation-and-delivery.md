# Validation and Delivery

実装後の手順: Phase 3.2(独立レビュー・実物確認)とPhase 4〜6(実装後の操作・結果表示・片付け)。

## Phase 3.2: レビューと実物の確認

`reviewer`がbranch全体を1回レビューし、親が指摘をまとめて直す。再レビューは利用者から見た動作の誤り(`FINDINGS`・`FAIL`)があったときだけ行い、書き方やチェック不足(`FIXES`)は直して全チェック通過で終える。

1. **verify-authorの合流**: Phase 2で起動していれば完了を待ち、`git worktree remove <worktree-path>-verify`で削除する(失敗時はパスと理由を報告)。作成できなかった場合は原因をPhase 5で示し、検証手順なしで続ける
2. **verifierの起動**: 画面(GUI・TUI・Web)の表示や操作を述べる完了条件のうち、自動チェックが実物の画面を操作していないもの(`review-only`や画面を持たない単体テストだけのもの)を挙げる。1件以上あれば`verifier`を新規起動し(`<run-dir>/verify.md`と対象番号を渡す)、完了を待たず手順3へ進む。無ければ起動しない
3. **reviewerの起動**: `--external-review`なら下の「外のレビューを使う」へ進む。`--pr-review`なら起動せず、`mechanical.md`のテスト弱体化候補を親が確認し(正当な理由が無ければ自分で戻す)、手順4へ進む。それ以外は`reviewer`を新規起動し、共通形式に加えて`ROUND: 1`、`<run-dir>/checks/implement/summary.md`、`<run-dir>/mechanical.md`のパスを渡す
4. **結果の回収**: `reviewer`と起動中の`verifier`の完了を待つ
   - `reviewer`: `## Review Verdict`の各フィールドをパースし、`LEFTOVER_FILES`にあれば親が消す
   - `verifier`: `zsh <skill-dir>/scripts/check_verification.sh <worktree> <run-dir> <カンマ区切り番号>`で結果を確かめる。結果無しや証拠ファイル無しの`PASS`は`INCONCLUSIVE`扱いとし、`LEFTOVER_FILES`にあれば親が消す
5. `FINDINGS`・`verifier`の`FAIL`・`FIXES`がいずれも無ければ手順8へ進む
6. **修正**: 修正前のHEAD(`git rev-parse HEAD`)を控え、親がすべてをまとめて直す
   - **`FINDINGS`と`FAIL`(動作の誤り)**: 例だけを直さず、コード変更前に1〜2を決め、修正後に3を行う
     1. **崩れた前提**: 実装が当然視していた誤った前提を1文で特定する
     2. **方針**: 前提を捨てる形へ直す。条件・状態の追加で前提を守るのは、追加後に前提が必ず成り立つとコードから示せるときだけにし、示せなければ書き直す。同じ判定が2か所にあれば1か所へ集める
     3. **入力の組み合わせ確認**: 誤った入力を要素(行の種類・入れ子・操作順・失敗時点など)へ分け、組み合わせをscriptで生成して変更前(base)と今の出力を比べる(新規振る舞いはcontractから期待値を決める)。差分がAcceptance Criteriaの要求だけになるまで直す。1回1分以内へ収める(baseの出力は1回だけ保存して再利用する)
   - **`FIXES`**: 示された場所と形だけ直し(上の1〜3は不要)、production codeの振る舞いを変えない。振る舞いが変わるものや事実誤認の指摘は直さず理由を`progress.md`の`## 実装の記録`へ残す。テスト修正で実装の誤りが見つかった場合は実装も直し、動作修正として手順7へ進む
   - 全チェック(`<name>`は`review`)を通して`commit_checked.sh`でcommitする。`FINDINGS`と`FAIL`が無く`FIXES`だけで振る舞いも変えていなければ、手順7を省き手順8へ進む
7. **差分の再確認**: 動作を直したときだけ行う
   - `reviewer`: `--external-review`では`mjun-review-loop`が再レビューを頼み、`--pr-review`ではPhase 4でbotが見るので、ここでは何もしない。それ以外は継続(不可なら前回の`## Review Verdict`を渡して新規起動)し、`ROUND`・基準commit・前回指摘ごとの対応(崩れた前提・方針・比べた入力数、`FIXES`結果)・最新summaryと`mechanical.md`のパスを渡す
   - `verifier`: 起動済みなら継続し、前回`FAIL`および今回の修正で振る舞いが変わりうる完了条件だけを再確認させる
   - 完了後に手順4と同様に回収する。`FINDINGS`か`FAIL`が残れば手順6から繰り返す(差し戻しは合計2周まで)。前回と同じ指摘の反復やテスト・contractの誤りを示す指摘なら、2周を待たずPhase 3.1'のdebuggerへ進む。収束しなければ中止する
8. **判定**
   - 全チェック成功・動作の誤りなし・`verifier`対象が全件`PASS` → `GO`
   - `GO`と同条件だが`INCONCLUSIVE`または`review-only`(verifierが`PASS`としたものを含む)がある → `MANUAL_VERIFY_REQUIRED`(止まらずPhase 4へ進み、Phase 5とPR本文へ手動確認項目と証拠を示す)
   - 収束せず中止 → `NO-GO`

Run Logの`feature:`行へ`review=<周回数>`、`reject=`、`fixes=<件数>`、`verify=reviewer <試した入力合計>`(`--external-review`は`verify=external <回数>`、`--pr-review`は`verify=pr-review`)、`validation=<判定>`を残す(`verifier`起動時は`verifier=PASS <n>, FAIL <n>, INCONCLUSIVE <n>`も足す)。

判定が`GO`か`MANUAL_VERIFY_REQUIRED`で`.mjun/verify/README.md`があれば、実物操作で確認できた振る舞いだけを[機能ファイルの形](../templates/verify-feature.md)で`.mjun/verify/features/<feature>.md`へ追記・更新し、`features/README.md`の索引も更新する。

### 外のレビューを使う

`--external-review`時は`reviewer`を起動しない(`mechanical.md`のテスト弱体化候補は親が確認し、正当な理由が無ければ自分で戻す)。

1. 手順2の後、Skill toolで`mjun-review-loop`を`<branch-name> --base <base-branch> --spec <run-dir>/contract.md`で呼ぶ。依頼がレビュー役や回数を指定していれば`--reviewer`・`--max`も渡す。未commitの変更があれば、呼ぶ前に`commit_checked.sh`でcommitする
2. loopの中の修正・検証・commitは、直すと決めた指摘を`FINDINGS`として手順6に従う。pushはしない
3. 指摘が0件か、残りがすべて見送りか、文書とコメントだけを直して終えて戻ったら、`verifier`の結果を回収して手順8へ進む(修正で振る舞いが変わりうる完了条件は`verifier`に再確認させる)。見送った指摘とその理由はPhase 5のFollow-upsへ残す
4. 上限の回数か同じ根本原因の再発で戻ったら、ユーザーが続行を選んだ場合を除いてdebuggerへ進み、修正後は親が再現コマンドと全チェックで確認する

### 規約指摘のlocal lint化

`FIXES`に規約を引用した構造的指摘(構文・名前・行で判定可能)があれば、`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh list <repo-root>`で既存keyを確認し、`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh add <repo-root> <key> <引用規約> <file:line> <1行要約>`で貯める(同じ種類は同じkebab-caseのkeyを使う)。

`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh list <repo-root> 2`に出力があれば、`lint-author`を新規起動(`<skill-dir>/../mjun-rule-lint/SKILL.md`を`--auto`で実行、作業dirは`<repo-root>`、一時dirは`<run-dir>/lint-author/`)し、完了を待たずPhase 4へ進む。

## Phase 4: commitとPR作成・merge

作業ディレクトリをworktreeの絶対パスへ切り替えて進める。外へ見せるsource参照はGitHub Issue番号だけとし、選ばれた操作までで止める。

1. **残り変更のcommit**: 未commitの変更があればSkill toolで`git-commit`を呼び、IDチェックを`log HEAD~1..HEAD`で実行する(検出時は`git commit --amend`)
2. **baseへの再同期**(`--no-pr`・`--merge`でも実行): `git fetch`で`<base-branch>`を最新にし、`git rebase`(remoteに同名branchがあれば`git merge`)で取り込む。conflict時は自動解決せず中止し、worktreeとbranchを残して衝突ファイルを報告する。再同期後に全チェック(`<name>`は`base-sync`)を回し、失敗があれば親が直して`git-commit`する(振る舞いを変えて直したときだけPhase 3.2手順7で再確認)。Run Logへ`base-sync=<CLEAN | FIXED | CONFLICT>`を足す
3. **branch全体のIDチェック**: `diff <base-branch>`と`log <base-branch>..HEAD`で実行する。コード検出は修正してcommitし、未pushのcommit message検出は書き直す(push済みなら報告に残す)
4. **`--no-pr`**: ここで終えてPhase 5へ進む
5. **`--merge`**: 起動中の`lint-author`があれば先に完了を待つ。メインrepositoryが`<base-branch>`かつcleanであることを確かめ、`git merge --ff-only <branch-name>`を実行する(不可ならworktreeとbranchを残して報告)。pushはしない
6. **`--pr`**: Skill toolで`github-pr-create`を呼ぶ(手順を再実装しない)
   - `language`にPhase 1の出力言語、briefに`Source: #N`があれば`spec`に番号を渡す
   - 検証の根拠として`review.log`、`--external-review`の最終結果、`verifier`の`PASS`行と証拠(画像があればパスと対応完了条件)を渡す
   - 作成後に`gh pr view <url> --json url,state,title,body`でURL・状態・`Closes #N`の有無を確認し、IDチェックを`text`で実行する(不足や検出があれば`gh pr edit <url> --body-file <file>`で直す)。作成失敗時はworktreeを残して中止する
7. **`--pr-review`**: PRの作成後、次を最大3回繰り返す
   1. `zsh <skill-dir>/scripts/review_bot.sh wait <PR URL> <HEADのSHA>`をbackgroundで実行し、終わるのを待つ(上限15分)
   2. `done 0`なら終える。`running`か`none`なら、レビュー未完了としてPhase 5で示して終える
   3. `done <n>`なら、同じworktreeでSkill toolで`github-resolve-pr-comment`をPR番号付きで呼び、指摘の確認・修正・push・返信まで行う。修正は全チェック(`<name>`は`pr-review`)を通してからcommitする。PR本文が事実と合わなくなれば`gh pr edit <url> --body-file <file>`で直す
   4. pushした修正が無ければ終える。3回目の修正はbotに見直されていないことをPhase 5で示す
8. 完了後、brief起点ならbriefの`status`を`done`にする

## Phase 5: 結果の表示

起動中の`lint-author`があれば完了を待ってから、次のテンプレートを埋めて報告する(項目の名前と順序は変えず、該当なしは「なし」)。Follow-upsは並べるだけにし、Issue化は聞かない。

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

- **Outcome**: `COMPLETE` / `PARTIAL`
- **Source / Branch / PR**: Issue番号とタイトル(またはsourceパス)、branch名、PR URL(`--no-pr`・`--merge`・`PARTIAL`は状況とbranch名)
- **変更概要**: `git diff --stat <base>..HEAD`のファイル数と増減行数
- **Checks**: チェック数と結果、`review-only`の番号と理由
- **AC coverage**: 紐付け済み完了条件数、`reviewer`が試した入力数と`review.log`パス(`--external-review`は回数・最後に残った指摘の件数・結果パス、`--pr-review`はbotのレビュー回数・指摘と見送りの件数・未完了ならその旨、`verifier`起動時は判定内訳・非`PASS`の詳細・結果パス)
- **Validation**: 判定(`PARTIAL`は未実施)、`INCONCLUSIVE`の理由と手動手順、`review-only`の手動確認項目と画像パス、検証手順と機能マップの更新結果
- **Base sync / Run Log / 未達の完了条件**: 同期結果、レビュー周回・差し戻し要約・修正件数、未達条件の番号・原因・再開条件
- **Follow-ups**: 今回対象外の懸念・`NOTES`・外レビューの見送り指摘を1行ずつ(contractが触らないと決めたものは除く)
- **Lint / model指定**: `lint-author`の作成結果・見送り理由、指定できなかったrole

## Phase 6: worktreeクリーンアップ

Phase 2で起動場所のworktreeを再利用した場合は、結果にかかわらずworktreeとlocal branchの両方を削除しない。今回作成した場合だけメインrepositoryから片付け、失敗時は強制せずパスとbranch名を報告する。

- `--pr`成功: PR headとlocal HEADの一致確認後、worktreeを削除し`git branch -D <branch-name>`(不一致なら両方残す)
- `--no-pr`成功: worktreeだけ削除しlocal branchは残す
- `--merge`成功: worktreeを削除し`git branch -d <branch-name>`
- `PARTIAL`: 未commit変更が無ければworktreeだけ削除してlocal branchを残す(変更ありなら両方残して警告)
- 失敗・中止・conflict・未収束: worktreeとlocal branchを残して報告する
- verify-author用worktree(`<worktree-path>-verify`)が残っていれば終了を待って削除する
- `<run-dir>`は`COMPLETE`なら削除し、それ以外は残す。`.mjun/evidence/<branch-name>/`は常に残す
