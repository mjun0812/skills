# Recovery

行き詰まりや差し戻し未収束時の原因調査(Phase 3.1')と、満たせない完了条件が残ったときの扱い。

## Phase 3.1': 原因調査

`debugger`には失敗した試行の細かい経緯を渡さず、別の目でroot causeを見直させる。

1. `debugger`を起動する。起動promptには失敗内容(行き詰まった原因、または未解消の`FINDINGS`とverifierの`FAIL`)と失敗ログのパスだけを書く(`progress.md`と差分は`debugger`が読む)
2. `## Debug Report`の`- NEXT_ACTION:`で分岐する
   - `RETRY`: `FIX_PLAN`と`NOTES`に従って親が直し、全チェックを通してcommitする(Phase 3.1の手順4〜6)。Phase 3.2から来た場合は、commit後に直した差分の確認(Phase 3.2の手順7)を1周だけ行う
   - `FIX_CHECK`: テスト・チェック側の誤り。`ROOT_CAUSE`と`FIX_PLAN`に従って親が直し、以降は`RETRY`と同じ
   - `RETURN_TO_SOURCE`: 中止し、contractと現実の矛盾箇所を示してsourceの書き直しを案内する(sourceは変更しない)
   - `STOP_FOR_HUMAN`: 中止し、`ROOT_CAUSE`と`HUMAN_QUESTION`(1問、選択肢付き)を示す
3. 同じ失敗での起動は2回まで。2回目は新しい証拠があるときだけ1回目の`## Debug Report`を渡して起動する。上限到達または新しい証拠なしで未解決なら、下の手順へ進む(Phase 3.2から来た場合は`NO-GO`として中止する)
4. `CATEGORY`と`NEXT_ACTION`をRun Logへ、後続で役立つ知見を`progress.md`の`## Implementation Notes`へ残す

## 満たせない完了条件が残ったとき

満たした完了条件までを成果として残し、`PARTIAL`で終える(Phase 3.2とPhase 4は行わない)。

1. 未commitの変更があれば未達の完了条件向けの書きかけ(`checks.txt`の行を含む)を取り除き、満たした完了条件だけで全チェック(`<name>`は`implement`)を回す。通れば`commit_checked.sh --remaining <未達の番号>`でcommitし、通らなければcommitせずworktreeとbranchを残す
2. Run Logへ`result=partial`と未達ごとの直接原因(`unmet=`)を残す
3. briefを`active`のままPhase 5へ進む

`PARTIAL`後にユーザーが続行を指示したら、差し戻しとdebuggerの回数を0へ戻し、残りの完了条件でPhase 3.1から再開する。
