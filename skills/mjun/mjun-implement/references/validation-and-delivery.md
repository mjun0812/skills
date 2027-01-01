# レビューから片付けまで

## 1. レビューする

1. `verify-author`を起動していれば完了を待ち、`<worktree>-verify`を消す。検証手順を作れていなければ、原因を報告に書いて続ける。
2. 画面 (GUI、TUI、Web) の表示や操作を述べる完了条件のうち、自動チェックが実物の画面を操作していないものがあれば、`verifier`を起動し、その番号を渡す。無ければ起動しない。
3. 親が新しいSubAgentを`reviewer`として起動し、`ROUND: 1`と、`<run-dir>/checks/implement/summary.md`、`<run-dir>/mechanical.md`のパスを渡す。`--external-review`では代わりに「別のagentにレビューさせる」に従う。`--pr`と`--pr-review`の併用時はPR作成後にbotのレビューを受ける。`reviewer`を使わないときは、`mechanical.md`の弱められたテストの候補を親が確かめ、理由の無いものを戻す。
4. 起動した各役の結果を待つ。PRのbotに任せる場合を除き、`reviewer`の`## Review Verdict`または`--external-review`の結果を得られなければ、`NO-GO`とし、手順8へ進む。`verifier`の結果は`zsh <skill-dir>/scripts/check_verification.sh <worktree> <run-dir> <番号,...>`で確かめ、証拠の無い`PASS`は`INCONCLUSIVE`とみなす。`LEFTOVER_FILES`は親が消す。
5. 指摘を親がまとめて直し、全チェック (`<name>`は`review`) を通して`commit_checked.sh`でcommitする。直す前のHEADを控えておく。
   - `FINDINGS`と`FAIL` (動作の誤り): 実装が当然と見ていた誤った前提を1文で書き、その前提を捨てる形に直す。直した後、入力の要素の組み合わせを1つのscriptで生成して変更前の出力と比べ、同じ原因の別の失敗が無いことを確かめる。scriptの実行は1分以内に収める。
   - `FIXES`: 示された場所だけを直す。振る舞いが変わるか、事実に合わない指摘は、直さずに理由を記録する。
6. 動作を直したときだけ、直した差分を確かめさせる。`FIXES`だけなら見直させない。
   - `reviewer`を継続し、周回、直す前のcommit、指摘ごとの対応、最新の`summary.md`と`mechanical.md`を渡す。継続できなければ、前回の`## Review Verdict`を渡して起動し直す。
   - `verifier`には、前回`FAIL`だった条件と、修正で変わりうる条件だけを確かめさせる。
   - 動作の誤りが残れば手順5に戻る。見直しは2周までとし、収束しないか同じ指摘が繰り返されたら、[recovery.md](recovery.md)に従う。
7. 判定する。
   - `GO`: 全チェックが通り、動作の誤りが無い
   - `MANUAL_VERIFY_REQUIRED`: `GO`と同じで、`INCONCLUSIVE`か`review-only`がある。止まらずに進み、手動で確かめることを報告とPRに書く
   - `NO-GO`: 必要なレビュー結果を得られなかったか、修正が収束しなかった
8. briefのRun Logに`review:`の行を足す。結果を得られなかった場合は`validation=NO-GO`と理由を記録し、「3. 報告する」へ進む。`verify=`は`reviewer <試した入力の件数>`、`external <回数>`、`pr-review`のどれかにする。`verifier`を起動したときは、`verifier=PASS <n>, FAIL <n>, INCONCLUSIVE <n>`も書く。
9. 判定が`GO`か`MANUAL_VERIFY_REQUIRED`で`.mjun/verify/README.md`があれば、実物の操作で確かめた振る舞いだけを、[機能ファイルの形](../templates/verify-feature.md)で`.mjun/verify/features/`に足し、索引も直す。各機能ファイルには、小機能・到達方法・操作と結果・注意点の4見出しを残す。

### 別のagentにレビューさせる

1. Skill toolで`mjun-review-loop`を、`<branch> --base <base> --spec <run-dir>/contract.md`で呼ぶ。依頼がレビュー役や回数を指定していれば、`--reviewer`と`--max`も渡す。
2. loopの中の修正は、上の手順5に従う。pushはしない。
3. 上限の回数か同じ根本原因の再発で戻り、ユーザーが続行を選ばなければ、[recovery.md](recovery.md)に従う。それ以外では手順4で`verifier`の結果を確認する。loop中の修正が影響する完了条件は`verifier`に再検証させ、最新の結果で判定する。見送った指摘とその理由は、報告のFollow-upsに載せる。

### 規約の指摘をlintにする

`FIXES`に、構文、名前、行で判定できる規約違反があれば、`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh list <repo-root>`で既存のkeyを見て、`backlog.sh add <repo-root> <key> <引用した規約> <file:line> <1行の要約>`で貯める。`backlog.sh list <repo-root> 2`に出力があれば、`lint-author`として新しいSubAgentを起動し、`<skill-dir>/../mjun-rule-lint/SKILL.md`を`--auto`で、`<repo-root>`を作業ディレクトリ、`<run-dir>/lint-author/`を一時ディレクトリとして実行させる。完了は待たず、報告(`--merge`ではmerge)の前に回収する。

## 2. 選ばれた操作を行う

`NO-GO`ならこの節を飛ばし、worktreeとbranchを残して中止理由を報告する。

1. 未commitの変更があれば、Skill toolで`git-commit`を呼び、`zsh <skill-dir>/scripts/check_internal_ids.sh log HEAD~1..HEAD`で内部識別子の言及が無いことを確かめる(見つかれば`git commit --amend`で直す)。
2. base branchをfetchし、`git rebase`で取り込む。remoteに同じ名前のbranchがあれば`git merge`にする。conflictは自動で解かず、worktreeとbranchを残して中止し、衝突したファイルを報告する。取り込んだ後に全チェック(`<name>`は`base-sync`)をやり直し、失敗があれば親が直してSkill toolで`git-commit`を呼ぶ(振る舞いを変えて直したときだけ、差分を確かめさせる)。Run Logに`base-sync=<CLEAN | FIXED | CONFLICT>`を足す。
3. `zsh <skill-dir>/scripts/check_internal_ids.sh`を、`diff <base>`と`log <base>..HEAD`で実行し、見つかった言及を消す。コードの変更はcommitし、未pushのcommit messageは書き直す(push済みなら報告に残す)。
4. 選ばれた方法(`--no-pr`、`--merge`、`--pr`)に応じて進める。
   - `--no-pr`: 何もしない。
   - `--merge`: 起動中の`lint-author`があれば先に完了を待つ。メインrepositoryがbase branchをcheckoutしていて未commitの変更が無いときだけ、`git merge --ff-only <branch>`を実行する。pushはしない。できなければ、worktreeとbranchを残して報告する。
   - `--pr`: Skill toolで`github-pr-create`を呼び、`language`に出力言語、`spec`にIssue番号、検証の根拠として`review.log`、レビューの結果、`verifier`の証拠を渡す。作られたPRに`Closes #N`が無いか、`check_internal_ids.sh text`が本文から見つけた言及があれば直す。
5. `--pr`と`--pr-review`の併用時は次を最大3回繰り返す。
   1. `zsh <skill-dir>/scripts/review_bot.sh wait <PR URL> <HEADのSHA>`をbackgroundで実行し、終わるのを待つ。
   2. `done 0`なら終える。`running`か`none`なら、レビューが終わっていないことを報告に書いて終える。
   3. `done <n>`なら、Skill toolで`github-resolve-pr-comment`をPR番号付きで呼ぶ。修正は全チェック (`<name>`は`pr-review`) を通してからcommitする。pushした修正が無ければ終える。3回目の修正はbotに見直されていないと報告に書く。
6. briefの`status`を`done`にする。

## 3. 報告する

起動中の`lint-author`があれば完了を待ってから、次の形で書く。該当の無い項目は「なし」とする。Follow-upsをIssueにするかは聞かない。

```markdown
## 実装結果

- Outcome: <COMPLETE | PARTIAL | 中止した理由>
- Source / Branch / PR: <Issue番号かパス、branch名、PRのURL>
- 変更概要: <何を変えたか。バグ修正なら、どの処理がどの条件で誤ったかと直し方。git diff --shortstat <base>...HEAD で確認したファイル数と増減行数>
- Checks: <件数と結果>
- 完了条件: <満たした件数、満たせなかった番号と原因。性能目標が未達なら、残り時間を占める関数・処理と実測値。PARTIALなら範囲か目標のどちらをどう変えるか、ユーザーへの質問>
- レビュー: <周回、直した指摘、試した入力の件数、記録のパス>
- Validation: <判定、verifierを起動したときはPASS/FAIL/INCONCLUSIVEの件数とPASS以外の詳細、手動で確かめることとその手順、証拠のパス>
- Base sync: <結果>
- Follow-ups: <実装を見送った追加要求と必要なsourceの更新、範囲外の懸念、NOTES、見送った指摘と理由。1行に1件>
```

検証手順、機能マップ、lintを作ったか更新したときは、それも1行ずつ足す。

## 4. 片付ける

使い回したworktreeとそのbranchは、結果にかかわらず残す。今回作ったものだけを片付け、消せないときは強制せずに報告する。

| 結果                | worktree                     | local branch                        |
| ------------------- | ---------------------------- | ----------------------------------- |
| `--pr`で成功        | 消す                         | PRのheadと一致すれば`git branch -D` |
| `--no-pr`で成功     | 消す                         | 残す                                |
| `--merge`で成功     | 消す                         | `git branch -d`                     |
| `PARTIAL`           | 未commitの変更が無ければ消す | 残す                                |
| 失敗、中止、`NO-GO` | 残す                         | 残す                                |

`<worktree>-verify`が残っていれば消す。`<run-dir>`は完了条件をすべて満たして終えたら消し、それ以外では残す。`.mjun/evidence/<branch>/`は常に残す。
