# Recovery

差し戻しが収束しないときの原因調査(Phase 3.1')と、満たせない完了条件が残ったときの扱い。

## Phase 3.1': 原因調査 (収束しないとき)

[implementation.md](implementation.md)のPhase 3.1で`BLOCKED`になったとき、同じ項目で2回戻しても全検査を通らないとき、引き継いでも満たした完了条件が増えなかったときと、[validation-and-delivery.md](validation-and-delivery.md)のPhase 3.2で差し戻しが収束しないときに行う。debuggerはfresh contextで起動し、失敗した試行の経緯は渡さない。経緯を知らない目で、root causeを見直させるためである。

1. debuggerを起動する。起動promptには、失敗の内容(`BLOCKER`、または直らなかったreviewerの`FINDINGS`とverifierの`FAIL`)と、失敗したコマンドのログのパスを書く。完了条件の一覧、採用済みの検査、Implementation Notesは`progress.md`にあり、差分はdebuggerが自分で読む
2. `## Debug Report` の `- NEXT_ACTION:` をパースする
   - `RETRY`: `FIX_PLAN`と`NOTES`を渡して新しいimplementerを起動し、Phase 3.1の手順2から続ける。Phase 3.2から来た場合は、commitした後に、直した差分の確認(Phase 3.2の手順4)を1周だけ行う
   - `FIX_CHECK`: 検査自体の誤り。implementerに`ROOT_CAUSE`と`FIX_PLAN`を渡して検査を直させる。以降は`RETRY`と同じ。検査の変更前後と理由は、reviewerへ渡す
   - `RETURN_TO_SOURCE`: 中止し、contractと現実の矛盾箇所を示して、sourceの書き直しが要ると案内する。sourceは変更しない
   - `STOP_FOR_HUMAN`: 中止し、`ROOT_CAUSE` と `HUMAN_QUESTION` (1問、選択肢付き) を示す
3. debuggerは同じ失敗で2回まで起動する。2回目は、1回目の後に新しい証拠(新しい失敗出力や別の指摘)があるときだけ、1回目の`## Debug Report`を渡して起動する。上限に達した、または新しい証拠が無いまま解決しなければ、下の「満たせない完了条件が残ったとき」へ進む。Phase 3.2から来た場合は、`NO-GO`として中止する
4. `CATEGORY`と`NEXT_ACTION`をRun Logに、以降の実装でも役立つ知見をImplementation Notesに残す

## 満たせない完了条件が残ったとき

原因調査を経ても満たせない完了条件があるときは、満たした完了条件までを成果として残し、`PARTIAL`で終える。レビューと配送は、全完了条件がそろってから行うものなので、Phase 3.2とPhase 4は行わない。

1. worktreeに未commitの変更があれば、最後のStatus ReportをPhase 3.1の手順2と同じく確かめる。満たせない完了条件を除いて報告を採用し、全検査(`<name>`は`implement`)を実行する。通れば、Phase 3.1の手順3と同じくcommitする。通らなければ、implementerを継続して、満たせない完了条件のための書きかけを取り除かせ、通ってからcommitする。それでも通らなければcommitせず、worktreeとbranchを残す
2. Run Logに、`result=partial`と、満たせない完了条件ごとの直接原因(`unmet=`)を残す
3. briefをactiveのままにして、Phase 5へ進む

`PARTIAL`の後にユーザーが続行を指示したら、差し戻しとdebuggerの回数を0に戻し、残りの完了条件でPhase 3.1からやり直す。
