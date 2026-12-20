# Recovery

実装中に行き詰まったときや差し戻しが収束しないときの原因調査(Phase 3.1')と、満たせない完了条件が残ったときの扱い。

## Phase 3.1': 原因調査(行き詰まったとき・収束しないとき)

debuggerには、失敗した試行の細かい経緯を渡さない。経緯から離れた目でroot causeを見直させるためである。

1. debuggerを起動する。起動promptには、失敗の内容(行き詰まった原因、または直らなかったreviewerの`FINDINGS`とverifierの`FAIL`)と、失敗したコマンドのログのパスを書く。完了条件の一覧、採用済みの検査、実装の記録、Implementation Notesは`progress.md`にあり、差分はdebuggerが自分で読む
2. `## Debug Report` の `- NEXT_ACTION:` をパースする
   - `RETRY`: `FIX_PLAN`と`NOTES`に従って親が修正し、全検査を通してcommitする(Phase 3.1の手順5〜7)。Phase 3.2から来た場合は、commitした後に直した差分の確認(Phase 3.2の手順7)を1周だけ行う
   - `FIX_CHECK`: 検査自体の誤り。`ROOT_CAUSE`と`FIX_PLAN`に従って親が検査を直す。以降は`RETRY`と同じ
   - `RETURN_TO_SOURCE`: 中止し、contractと現実の矛盾箇所を示して、sourceの書き直しが要ると案内する。sourceは変更しない
   - `STOP_FOR_HUMAN`: 中止し、`ROOT_CAUSE` と `HUMAN_QUESTION` (1問、選択肢付き) を示す
3. debuggerは同じ失敗で2回まで起動する。2回目は、1回目の後に新しい証拠(新しい失敗出力や別の指摘)があるときだけ、1回目の`## Debug Report`を渡して起動する。上限に達した、または新しい証拠が無いまま解決しなければ、下の「満たせない完了条件が残ったとき」へ進む。Phase 3.2から来た場合は、`NO-GO`として中止する
4. `CATEGORY`と`NEXT_ACTION`をRun Logに、以降の作業でも役立つ知見を`progress.md`の`## Implementation Notes`に残す

## 満たせない完了条件が残ったとき

原因調査を経ても満たせない完了条件があるときは、満たした完了条件までを成果として残し、`PARTIAL`で終える。レビューと配送は、全完了条件がそろってから行うものなので、Phase 3.2とPhase 4は行わない。

1. worktreeに未commitの変更があれば、満たせない完了条件のための書きかけ(検査のファイルの行を含む)を取り除き、満たした完了条件だけで全検査(`<name>`は`implement`)を実行する。通れば、Phase 3.1の手順7と同じく`commit_checked.sh --remaining <未達の番号>`でcommitする。通らなければcommitせず、worktreeとbranchを残す
2. Run Logに、`result=partial`と、満たせない完了条件ごとの直接原因(`unmet=`)を残す
3. briefをactiveのままにして、Phase 5へ進む

`PARTIAL`の後にユーザーが続行を指示したら、差し戻しとdebuggerの回数を0に戻し、残りの完了条件でPhase 3.1からやり直す。
