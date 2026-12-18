# Implementation

Phase 3.1 (実装と親の検査)の手順と、Run Logの形式。role、受け渡しファイル、検査の扱いは[SKILL.md](../SKILL.md)のPhase 3にある。

## Run Log

briefを起点にした場合は、briefの末尾の`## Run Log`に、実装の結果とレビューの結果を1行ずつ追記する。種類ごとの結果を、後で振り返れるようにするためである。設計docを起点にした場合は残さない。後で原因を分析する材料なので、commit前の差し戻し回数(`precheck=`)、引き継ぎの回数(`handoff=`)、レビューの周回数(`review=`)、差し戻しの証拠種別(`reject=`)、まとめて直した件数(`fixes=`)、debuggerの分類を残す。証拠種別は、a (失敗コマンドの出力)、b (file:line + 引用)、verify (verifierの`FAIL`)のいずれか。種別の後に、何が誤っていたかを1文で書く。種別だけでは、同じ失敗を繰り返しているかを後から判断できないからである。

```text
- implement: result=done
- implement: precheck=1 | handoff=1 | review-only=3 | result=done
- implement: precheck=2 | debug=LOGIC_ERROR→RETRY | result=partial | unmet=[7: 外部APIの認証情報が無い]
- feature: review=2 | reject=[a: 空の一覧を渡すと落ちる, verify: 完了条件3の並び順が逆] | fixes=2 | verify=PASS 12, FAIL 0, INCONCLUSIVE 1 | validation=MANUAL_VERIFY_REQUIRED | base-sync=CLEAN
```

## Phase 3.1: 実装と親の検査

contractの全完了条件を1つのimplementerに渡し、全検査を通った時点でcommitする。contractを先に分けることはしない。完了条件の一覧が、そのまま残りの作業の一覧になる。implementerが1回で終えられなかったときだけ、そこまでをcommitして、残りの完了条件を新しいimplementerへ渡す。

1. `prepare_run.sh`で受け渡しファイルを作り、implementerを起動する
2. `## Status Report`の`- STATUS:`をパースする
   - `READY_FOR_REVIEW`と`HANDOFF`: 次の順に確かめ、どこかで失敗したら同じimplementerを継続して直させる(原因がcontractの範囲の外にあれば`BLOCKED`で返させる)。回数を`precheck=`に残す。同じ項目で2回戻しても残るなら、`BLOCKED`と同じ原因調査へ進む。変更前から同じように失敗していた証拠がある項目と、Implementation Notesにある既知のflakyテストは除く
     1. `CHECKS`に、FAILのコマンド、完了しなかった実行(hang、timeout、途中で止めたもの)、実行しなかったコマンドが無い
     2. 全検査の終了コードが0か3である(`<name>`は`implement`)。変更と無関係に見えるテストだけが落ちたら、そのテストを単独で2回まで実行し直す。単独では通り、失敗が変更ファイルを通らないと示せれば、flakyとして`progress.md`のImplementation Notesに記録して先へ進む
     3. 報告の内容を採用できる。`CHECK_FILES`は検査・fixture・テストヘルパーだけでproduction codeを含まない。全検査が挙げた「検査の行が無い完了条件」は、どれも`REVIEW_ONLY`か、`HANDOFF`の`REMAINING`にある。「採用済みの検査から消えた行」には、完了条件に基づく理由がある(変更前後と理由は、Phase 3.2でreviewerへ渡す)。バグ修正では`REPRODUCTION`に証拠の段階と修正前後の出力があり、testより下の段階なら、不具合の修正を確かめる完了条件を`REVIEW_ONLY`と同じに扱う。`kind: feature`のbriefでは、`REPRODUCTION`に、変更前の実行の出力のパス、失敗したテストの数、失敗の原因がある。Phase 3.2の差し戻しを直した報告では、`REWORK`に、動作の誤りごとの崩れた前提、選んだ方針、比べた入力と件数と、`FIXES`の番号ごとの結果がある。不足はimplementerに1回だけ補わせ、それでも足りなければ`BLOCKED`と同じ原因調査へ進む

     すべて通れば、手順3へ進む

   - `NEEDS_CONTEXT`: `MISSING`の情報を用意して1回だけimplementerを継続する。それでも解決しなければ中止し、Phase 1と同じ形でユーザーに質問する
   - `BLOCKED`: Phase 3.1'のdebuggerへ進む
3. worktreeの変更(検査ファイルを含む)をcommitする。Conventional Commits形式で、変更の目的を要約したmessageを`<run-dir>/commit-message.txt`に書き、`zsh <skill-dir>/scripts/commit_checked.sh [--remaining <REMAININGの番号>] [--review-only <review-onlyの番号>] <worktree> <run-dir> <run-dir>/commit-message.txt`を実行する。番号はカンマで区切る。scriptは、commitし、検査のファイルを採用済みにし、`progress.md`の完了条件の状態とreview-onlyの印を書き直して、commit messageにID検査を実行する(検出されたら`git commit --amend`で直す)。報告を採用でき、review-onlyも引き継ぎも無いときは、全検査とこのscriptを`&&`でつないで1回で実行してよい。検査を通った変更をすぐcommitしておけば、中断しても成果は失われない。Issueには書き込まない
   - implementerの`CONVENTION_FIXES`があれば、直した規約違反をcommitの本文に1行ずつ書く
   - 実装したdecision (briefの`## 決めたこと`や設計docに書かれた判断)のうち、より単純な方法や既存の慣例を採らなかったものと、制約やtrade-offを受け入れたものは、採った方法、採らなかった案、理由をcommitの本文に文章で書く。理由はコードに残らず、briefや設計docはrepositoryに入らないので、後から理由を辿れる場所はcommitだけになる
4. `HANDOFF`だったときは、残りの完了条件を新しいimplementerへ渡す。`progress.md`の完了条件の一覧で、`REMAINING`に無い完了条件を満たしたものとし、`HANDOFF_NOTES`をImplementation Notesに足してから、新しいimplementerを起動して手順2から続ける。前のimplementerは継続しない。回数を`handoff=`に残す。前のcommitから、満たした完了条件が1件も増えていなければ、引き継がずにPhase 3.1'のdebuggerへ進む。引き継いでも同じところで止まるからである
5. `READY_FOR_REVIEW`だったときは、Run Logに結果を残してPhase 3.2へ進む。review-onlyの完了条件があれば`review-only=<件数>`を足す。Status Reportは、Phase 3.2でreviewerに渡すために`progress.md`に足す
