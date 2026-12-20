# Implementation

Phase 3.1(親による実装と全チェック)の手順とRun Logの形式。受け渡しファイルと全チェックの仕様は[SKILL.md](../SKILL.md)のPhase 3に従う。

## Run Log

brief起点のときだけ、末尾の`## Run Log`へ実装とレビューの結果を1行ずつ追記する(設計doc起点では残さない)。差し戻しの証拠種別は`a`(失敗コマンド出力)・`b`(`file:line`+引用)・`verify`(verifierの`FAIL`)のいずれかで、後ろに誤りの内容を1文で書く。

```text
- implement: result=done
- implement: review-only=3 | result=done
- implement: debug=LOGIC_ERROR→RETRY | result=partial | unmet=[7: 外部APIの認証情報が無い]
- feature: review=2 | reject=[a: 空の一覧を渡すと落ちる, verify: 完了条件3の並び順が逆] | fixes=2 | verify=reviewer 9 | validation=MANUAL_VERIFY_REQUIRED | verifier=PASS 12, FAIL 0, INCONCLUSIVE 1 | base-sync=CLEAN
```

## Phase 3.1: 実装と全チェック

1. `prepare_run.sh`で`<run-dir>`を作る
2. 実装前に次を読む
   - `<skill-dir>/../mjun-principles/SKILL.md`: 当てはまる原則は`<run-dir>/principles/`の本文を読んで従う(規約・周囲のコードと食い違えばそちらを優先)
   - briefなら`<run-dir>/kind-<kind>.md`の「実装」節
3. contractと対象コードを読み、`kind-<kind>.md`の観点に従って実装し、完了条件ごとのチェックを`<run-dir>/checks.txt`へ足す
   - 範囲外の変更やcontractと現実の矛盾は回避せず、Phase 3.1'のdebuggerかユーザー確認へ進む
   - 変更するファイルに規約(`AGENTS.md`・`CLAUDE.md`)違反があれば、外から観察できる振る舞いを変えない範囲で直しcommit本文に書く。振る舞いが変わる違反は直さず`progress.md`の`## 実装の記録`へ懸念として残す
   - テストは`test-behavior-not-implementation.md`の2つの思考実験で確かめ、既存回帰チェックのGREENを保つ
   - 作業途中の実行は変更ファイルと対象テストへ絞る
   - 自動チェックで覆えない完了条件は`review-only`とし、理由・充足コードパス・手動確認方法を`progress.md`の`## 実装の記録`へ書く
4. 全チェック(`full_checks.sh`、`<name>`は`implement`)を回す
   - 終了コード1: 失敗ログを読んで直す。無関係に見えるテストだけが落ちたら単独で2回まで再実行し、単独成功かつ変更ファイルを通らないと示せればflakyとして`progress.md`の`## Implementation Notes`へ記録して先へ進む。同じ原因で2回直しても通らないか、完了条件を満たせないならPhase 3.1'へ進む
   - 終了コード3: 未紐付けの完了条件がすべて`review-only`であり、採用済みチェックからの削除行に完了条件上の理由があることを確かめる。不足があれば`checks.txt`を補って再実行する
5. `progress.md`の`## 実装の記録`へ`reviewer`向けの材料を書き出す
   - バグ修正: 証拠の段階(`test` / `observation` / `instrumentation`と`test`に届かない理由)、再現手順、修正前後の出力、原因(1〜2文)
   - `kind: feature`: 変更前の実行出力パス、失敗テスト数、失敗原因
   - `kind: perf`: 試行の表、最初と最後の値、計測出力
   - `review-only`の完了条件: 自動化できない理由、充足コードパス、手動確認方法
   - 採用済みチェックの変更・削除: 変更前後と理由
   - 実装中に見つけた範囲外の懸念(Follow-ups候補)
6. Conventional Commits形式で変更目的を要約したmessageを`<run-dir>/commit-message.txt`へ書き、commitする(Issueへは書き込まない)

   ```bash
   zsh <skill-dir>/scripts/commit_checked.sh [--review-only <カンマ区切り番号>] <worktree> <run-dir> <run-dir>/commit-message.txt
   ```

   - IDチェックに引っかかったら`git commit --amend`で直す
   - 実装中の規約違反を直した場合はcommit本文へ1行ずつ書く
   - briefの`## 決めたこと`や設計docの判断のうち、単純案や既存慣例を採らなかったもの・制約やtrade-offを受け入れたものは、採った方法・採らなかった案・理由をcommit本文へ書く

7. Run Logへ結果を残して(`review-only`があれば`review-only=<件数>`を追加)Phase 3.2へ進む
