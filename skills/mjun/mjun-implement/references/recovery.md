# 行き詰まったとき

## 原因を調べる

1. `debugger`を新しく起動する。渡すのは、失敗の内容 (残った`FINDINGS`や`FAIL`を含む) とログのパスだけにし、試した経緯は書かない。
2. `## Debug Report`の`NEXT_ACTION`に従う。
   - `RETRY`、`FIX_CHECK`: `FIX_PLAN`に従って親が直し、全チェックを通してcommitする。レビューの後なら、直した差分をもう1回だけ確かめさせる。
   - `RETURN_TO_SOURCE`: 中止し、contractと現実が矛盾する箇所を示して、sourceの書き直しを案内する。
   - `STOP_FOR_HUMAN`: 中止し、`ROOT_CAUSE`と`HUMAN_QUESTION`を示す。
3. 同じ失敗での起動は2回までにする。2回目は新しい証拠があるときだけ、前回の報告と一緒に渡して起動する。それでも直らなければ、実装中なら次の節へ進み、レビューの後なら`NO-GO`として中止する。
4. `CATEGORY`と`NEXT_ACTION`をRun Logに残し、後続で役立つ知見を`progress.md`の`## Implementation Notes`に残す。

## 満たせない完了条件が残ったとき

満たした完了条件までを成果とし、`PARTIAL`で終える。レビュー、PR作成、mergeは行わない。

1. 満たせない完了条件のための書きかけを取り除き、全チェックを通して`commit_checked.sh --remaining <満たせない番号>`でcommitする。通らなければ、commitせずにworktreeとbranchを残す。
2. Run Logに、`result=partial`と、満たせない理由(`unmet=`)を書く。briefは`active`のまま、[validation-and-delivery.md](validation-and-delivery.md)の報告と片付けへ進む。
3. 報告の中で、未達の条件と`debugger`が確かめた原因を示し、範囲か目標をどう変えるかユーザーに尋ねる。性能の計測値は`kind-perf.md`に従う。

`PARTIAL`後にユーザーが続行を指示したら、差し戻しと`debugger`の回数を0に戻し、残りの完了条件で[implementation.md](implementation.md)から再開する。
