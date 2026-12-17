# Task Loop

Phase 3.0 (実装準備)とPhase 3.1 (実装と親の検査)をtaskごとに繰り返す手順と、Run Logの形式。role、受け渡しファイル、検査の扱いは [SKILL.md](../SKILL.md)のPhase 3にある。

## Run Log

briefを起点にした場合は、briefの末尾の `## Run Log` に、taskごとに1行を追記する。種類ごとの結果を、後で振り返れるようにするためである。設計docを起点にした場合は残さない。後で原因を分析する材料なので、commit前の差し戻し回数 (`precheck=`)、レビューの周回数 (`review=`)、差し戻しの証拠種別 (`reject=`)、まとめて直した件数 (`fixes=`)、debuggerの分類を残す。証拠種別は、a (失敗コマンドの出力)、b (file:line + 引用)、verify (verifierの `FAIL`) のいずれか。種別の後に、何が誤っていたかを1文で書く。種別だけでは、同じ失敗を繰り返しているかを後から判断できないからである。

```text
- T-001: result=done
- T-002: precheck=1 | result=done
- T-005: review-only=3 | result=done
- T-006: precheck=2 | debug=LOGIC_ERROR→RETRY_TASK | result=done
- feature: review=2 | reject=[a: 空の一覧を渡すと落ちる, verify: 完了条件3の並び順が逆] | fixes=2 | verify=PASS 12, FAIL 0, INCONCLUSIVE 1 | validation=MANUAL_VERIFY_REQUIRED | base-sync=CLEAN
```

## Phase 3.0: 実装準備(taskごと、実装前)

taskの成功の定義(`TASK_BRIEF`)を揃える。

1. taskの `Blocked by` がすべて `done` であることを確かめ直し、満たさなければ依存待ちへ戻す。会話内のキューでtaskを `Status: in-progress` にする。taskを隔離するときに戻す先として、HEADと `git status --porcelain` を記録しておく
2. 親がtaskのAcceptance Criteria、Done when、関係するdecision、検証コマンドを `TASK_BRIEF` にまとめ、taskの `brief.md` を書く。新しい設計や検査はここで作らない

## Phase 3.1: 実装と親の検査 (taskごと)

taskを1つのimplementerに渡し、親の検査を通った時点でcommitしてdoneにする。taskは1つずつ直列に処理する。reviewerはtaskごとには起動しない。全taskが終わった後に、branch全体をPhase 3.2で1回レビューする。

1. taskの `brief.md` が先行のtaskで採用した検査まで反映していることを確かめ、implementerを起動する
2. `## Status Report` の `- STATUS:` をパースする
   - `READY_FOR_REVIEW`: 次の順に確かめ、どこかで失敗したら同じimplementerを継続して直させる (原因がtaskの外にあれば `BLOCKED` で返させる)。回数を `precheck=` に残す。同じ項目で2回戻しても残るなら、`BLOCKED` と同じ原因調査へ進む。変更前から同じように失敗していた証拠がある項目と、Implementation Notesにある既知のflakyテストは除く
     1. `CHECKS_RUN` と `TESTS_RUN` に、FAILや完了しなかった実行 (hang、timeout、途中で止めたもの) が無い
     2. 報告の内容を採用できる。`CHECK_FILES` は検査・fixture・テストヘルパーだけでproduction codeを含まず、`CHECK_COMMANDS` はAcceptance Criterionに対応している。採用済みコマンドを削除・変更していれば、Acceptance Criteriaに基づく理由がある (変更前後と理由は、Phase 3.2でreviewerへ渡す)。コマンドの無いcriterionのtaskと、implementerの `REVIEW_ONLY` は、review-onlyに加える。バグ修正では `REPRODUCTION` に証拠の段階と修正前後の出力があり、testより下の段階のtaskはreview-onlyに加わっている。`kind: feature` のbriefでは、`REPRODUCTION` に完了条件ごとのテストの変更前の失敗と変更後の成功がある。Phase 3.2の差し戻しを直した報告では、`REWORK` に、動作の誤りごとの崩れた前提、選んだ方針、比べた入力と件数と、`FIXES` の番号ごとの結果がある。不足はimplementerに1回だけ補わせ、それでも足りなければ `BLOCKED` と同じ原因調査へ進む。採用した内容で `brief.md` を書き直す
     3. 採用した `CHECK_COMMANDS` とtaskに関係する検証コマンドが、親の `run_checks.sh` (`<name>` は `<task-id>`) で通る。変更と無関係に見えるテストだけが落ちたら、そのテストを単独で2回まで実行し直す。単独では通り、失敗が変更ファイルを通らないと示せれば、flakyとしてImplementation Notesと `brief.md` に記録して先へ進む
     4. `check_mechanical.sh <worktree> HEAD --out <run-dir>/<task-id>/mechanical.md` が通る

     すべて通れば、手順3へ進む

   - `NEEDS_CONTEXT`: `MISSING` の情報を用意して1回だけimplementerを継続する。それでも解決しなければ中止し、Phase 1と同じ形でユーザーに質問する
   - `BLOCKED`: Phase 3.1'のdebuggerへ進む
3. worktreeでtaskの変更 (検査ファイルを含む) をcommitしてから、会話内のキューでtaskを `Status: done` にする。commitはConventional Commits形式で、taskのタイトルを要約したmessageにし、ID検査を `log HEAD~1..HEAD` で実行する (検出されたら `git commit --amend` で直す)。この順序で「done = commit済み」が常に成り立ち、中断してもdoneのtaskのコードは失われない。Issueには書き込まない
   - implementerの `CONVENTION_FIXES` があれば、直した規約違反をcommitの本文に1行ずつ書く
   - taskが実装したdecision (`brief.md` の関係するdecision) のうち、より単純な方法や既存の慣例を採らなかったものと、制約やtrade-offを受け入れたものは、採った方法、採らなかった案、理由をcommitの本文に文章で書く。理由はコードに残らず、briefや設計docはrepositoryに入らないので、後から理由を辿れる場所はcommitだけになる
4. Run Logに結果を残す。review-onlyのtaskには `review-only=<criterionの件数>` を足す。Status Reportは、Phase 3.2でreviewerに渡すために保持する
5. task横断で役立つ発見は、Implementation Notesとして1行で控え、以降のtaskの `brief.md` に含める
