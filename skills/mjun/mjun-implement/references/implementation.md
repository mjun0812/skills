# Implementation

Phase 3.1 (親による実装と全検査)の手順と、Run Logの形式。role、受け渡しファイル、検査の扱いは[SKILL.md](../SKILL.md)のPhase 3にある。

## Run Log

briefを起点にした場合は、briefの末尾の`## Run Log`に、実装の結果とレビューの結果を1行ずつ追記する。種類ごとの結果を、後で振り返れるようにするためである。設計docを起点にした場合は残さない。後で原因を分析する材料なので、レビューの周回数(`review=`)、差し戻しの証拠種別(`reject=`)、まとめて直した件数(`fixes=`)、debuggerの分類を残す。証拠種別は、a (失敗コマンドの出力)、b (file:line + 引用)、verify (verifierの`FAIL`)のいずれか。種別の後に、何が誤っていたかを1文で書く。種別だけでは、同じ失敗を繰り返しているかを後から判断できないからである。

```text
- implement: result=done
- implement: review-only=3 | result=done
- implement: debug=LOGIC_ERROR→RETRY | result=partial | unmet=[7: 外部APIの認証情報が無い]
- feature: review=2 | reject=[a: 空の一覧を渡すと落ちる, verify: 完了条件3の並び順が逆] | fixes=2 | verify=reviewer 9 | validation=MANUAL_VERIFY_REQUIRED | verifier=PASS 12, FAIL 0, INCONCLUSIVE 1 | base-sync=CLEAN
```

## Phase 3.1: 実装と全検査

contractの全完了条件を親がworktree内で実装し、全検査を通したうえでcommitする。

1. `prepare_run.sh`で受け渡しディレクトリ`<run-dir>`を作る
2. 実装に入る前に、次を読む
   - `<skill-dir>/../mjun-principles/SKILL.md` (原則の索引)。当てはまる原則は`<run-dir>/principles/`の本文を読んで従う。原則は、repositoryの規約と周りのコードが何も決めていないときの判断基準であり、規約や周りのコードと食い違えばそちらに従う
   - briefなら、`<run-dir>/kind-<kind>.md`の「実装」の節
3. contractと対象コードを読み、各完了条件をどう実装・検証するか決める
   - バグ修正(`kind: bug`)では、production codeを直す前に修正前の証拠を取り、原因を1〜2文で説明できるまで特定してから直す
   - 新規機能(`kind: feature`)では、production codeを変える前に完了条件ごとのテストを書いて変更前に失敗することを確かめ、その出力を`<run-dir>/`へ保存する
   - 性能改善(`kind: perf`)では、変更を1つずつ同じコマンドと条件で計測し、効かない変更を戻して試行の表を残す
   - refactoring (`kind: refactor`)では、整理する箇所のテストが薄ければ先に今の振る舞いを固定するテストを書く
4. 実装し、完了条件ごとの検査を作る
   - contractとそのdecisionに従い、変更をcontractの範囲に閉じる。範囲外の変更が要る場合やcontractと現実が矛盾する場合は、回避せずPhase 3.1'のdebuggerかユーザー確認へ進む
   - この作業が変えるファイルにrepositoryの規約(`AGENTS.md`・`CLAUDE.md`)への既存の違反があれば、外から観察できる振る舞い(出力、戻り値、保存されるデータ)を変えずに直せる範囲で直し、commit本文に書く。直すと振る舞いが変わる違反は直さず、`progress.md`の`## 実装の記録`に懸念として残す
   - テストは`test-behavior-not-implementation.md`の2つの思考実験(振る舞いを壊したら落ちるか、内部だけを変えても通るか)で確かめて残す。既存の回帰検査のGREENを保ち、期待値を実装に合わせて弱めない
   - repositoryに残るもの(テスト名、関数名、ファイル名、fixture名、コメント、ログ、エラーメッセージ)に、`.mjun/`のパス、完了条件の番号、「briefによると」のようなcontractへの言及を書かない
   - 作業途中のlint・型検査・テストは変更ファイルと対象テストに絞る
   - 完了条件ごとの検証コマンドを、`<run-dir>/checks.txt`の末尾へ1行に1コマンドで足し、直前の行に`# <完了条件の番号>`を書く(1つのコマンドが複数の完了条件を確かめるなら`# 3, 4`)。番号の行には番号だけを書いてコマンドとの間に空行やコメントを挟まない。新しいコマンドを考案するより、CIやpre-commitなどrepositoryの自動化が使うコマンドを優先する。自動検査で覆えない完了条件は`review-only`とし、理由・充足を示すコードパス・手動確認方法を`progress.md`の`## 実装の記録`に書く
5. 全検査(`full_checks.sh`、`<name>`は`implement`)を実行する
   - 終了コードが1なら、失敗したコマンドのログを読んで直し、通るまでやり直す。変更と無関係に見えるテストだけが落ちたら、そのテストを単独で2回まで実行し直す。単独では通り、失敗が変更ファイルを通らないと示せれば、flakyとして`progress.md`の`## Implementation Notes`に記録して先へ進む。同じ原因で2回直しても通らないとき、または完了条件を満たせないときは、Phase 3.1'のdebuggerへ進む
   - 終了コードが3のときは、挙がった「検査の行が無い完了条件」がどれも`review-only`であり、「採用済みの検査から消えた行」に完了条件に基づく理由があることを確かめる。漏れがあれば`checks.txt`を補って全検査をやり直す
6. `progress.md`の`## 実装の記録`に、`reviewer`が確かめる材料を書き出す
   - バグ修正: 証拠の段階(`test` / `observation` / `instrumentation`、`test`でなければ届かない理由)、再現手順、修正前後の出力、原因の説明(1〜2文)
   - `kind: feature`のbrief: 変更前の実行出力のパス、失敗したテストの数、失敗の原因
   - `kind: perf`のbrief: 試行の表、最初の値と最後の値、計測出力
   - `review-only`の完了条件: 自動検査で覆えない理由、充足を示すコードパス、手動確認方法
   - 採用済みの検査を変更・削除した場合の変更前後と理由
   - 実装中に見つけた範囲外の懸念(Phase 5のFollow-ups候補)
7. worktreeの変更(検査ファイルを含む)をcommitする。Conventional Commits形式で変更の目的を要約したmessageを`<run-dir>/commit-message.txt`に書き、`zsh <skill-dir>/scripts/commit_checked.sh [--review-only <review-onlyの番号>] <worktree> <run-dir> <run-dir>/commit-message.txt`を実行する。番号はカンマで区切る。scriptはcommitし、検査のファイルを採用済みにし、`progress.md`の完了条件の状態と`review-only`の印を書き直して、commit messageにID検査を実行する(検出されたら`git commit --amend`で直す)。Issueには書き込まない
   - 直した既存の規約違反があれば、commitの本文に1行ずつ書く
   - 実装したdecision (briefの`## 決めたこと`や設計docに書かれた判断)のうち、より単純な方法や既存の慣例を採らなかったものと、制約やtrade-offを受け入れたものは、採った方法、採らなかった案、理由をcommitの本文に文章で書く。理由はコードに残らず、briefや設計docはrepositoryに入らないので、後から理由を辿れる場所はcommitだけになる
8. Run Logに結果を残してPhase 3.2へ進む。`review-only`の完了条件があれば`review-only=<件数>`を足す
