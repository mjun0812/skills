# Recovery

taskをblockedへ移すときの隔離と、差し戻しが収束しないときの原因調査 (Phase 3.1') の手順。止まったtaskがあっても、独立したtaskは進め続けることが目的である。

## 自律継続とtaskの隔離

- taskをblockedへ移すときは、その作業の変更だけを、Phase 3.0の開始時に記録した状態へ戻す。戻してよいのは、その作業で変更したと示せるtracked pathと、その作業で作成したと示せるuntracked pathだけである。対象を特定できなければ中止する。worktree全体へのresetやcleanは、他の変更を失うので使わない
- blockedにするtaskには、会話内のキューで `Status: blocked`、`Blocked reason: <直接原因>`、`Resume when: <再開条件>` を持たせる。Run Logにも原因を残し、blocked一覧へ加える
- blockedへ移したらキューを見直し、依存がすべてdoneの独立taskを続ける。blocked taskに依存するtaskは依存待ちに残す
- taskの分割・順序・依存だけを直す変更は、contractの意味(Acceptance Criteria、範囲、決めたこと、外から観察できる振る舞い)を変えず、既存ACを欠落・追加・再解釈しないなら、ユーザーに確認せず反映してよい。[分解規則](task-planning.md#分解規則) に従って会話内のキューを直す。contractの意味が変わるなら直さず、`RETURN_TO_SOURCE` として中止する
- 自動の再分解と、debuggerを受けたtask計画の修正は、それぞれ元taskごとに2回までとする。それでも実行できないtaskはblockedへ移す

## Phase 3.1': 原因調査 (収束しないとき)

[task-loop.md](task-loop.md) のPhase 3.1でBLOCKEDになったとき、同じ項目で2回戻しても親の検査を通らないときと、[validation-and-delivery.md](validation-and-delivery.md) のPhase 3.2で差し戻しが収束しないときに行う。debuggerはfresh contextで起動し、失敗した試行の経緯は渡さない。経緯を知らない目で、root causeを見直させるためである。

1. debuggerを起動する。起動promptには、失敗の内容 (`BLOCKER`、または直らなかったreviewerの `FINDINGS` とverifierの `FAIL`) と、失敗したコマンドのログのパスを書く。`TASK_BRIEF`、採用済みの検査、Implementation Notesはtaskの `brief.md` (Phase 3.2から来た場合は `<run-dir>/feature/brief.md`) にあり、差分はdebuggerが自分で読む
2. `## Debug Report` の `- NEXT_ACTION:` をパースする
   - `RETRY_TASK`: `FIX_PLAN` と `NOTES` を渡して新しいimplementerを起動し、Phase 3.1の手順2から続ける。Phase 3.2から来た場合は、commitした後に、直した差分の確認 (Phase 3.2の手順5) を1周だけ行う
   - `FIX_CHECK`: 検査自体の誤り。implementerに `ROOT_CAUSE` と `FIX_PLAN` を渡して検査を直させる。以降は `RETRY_TASK` と同じ。検査の変更前後と理由は、reviewerへ渡す
   - `RETURN_TO_TASKS`: `TASKS_CHANGE` が、contractの意味を変えずに、taskの分割・統合・順序・依存の変更か、contractが既に求めている前提taskの追加で済むかを確かめる。済むなら現在のtaskの変更を隔離の規則で戻し (Phase 3.2から来た場合はcommit済みなので戻さず、残りの仕事を新しいtaskにする)、`TASKS_CHANGE` と `ROOT_CAUSE` を根拠に上の規則で反映する。その後Phase 1の手順4からキューを組み直し、Phase 3.0から続ける。ACの追加・削除・再解釈、範囲や決めたことの変更、外から観察できる振る舞いの変更が要るなら、`RETURN_TO_SOURCE` として中止する
   - `RETURN_TO_SOURCE`: 中止し、contractと現実の矛盾箇所を示して、sourceの書き直しが要ると案内する。sourceは変更しない
   - `STOP_FOR_HUMAN`: 中止し、`ROOT_CAUSE` と `HUMAN_QUESTION` (1問、選択肢付き) を示す
3. debuggerは同じtaskで2回まで起動する。2回目は、1回目の後に新しい証拠 (新しい失敗出力や別の指摘) があるときだけ、1回目の `## Debug Report` を渡して起動する。上限に達した、または新しい証拠が無いまま解決しなければ、taskをblockedへ移し、独立したtaskを続ける。Phase 3.2から来た場合は、blockedにせず `NO-GO` として中止する。blockedの後にユーザーが続行を指示したら、そのtaskの差し戻しとdebuggerの回数を0に戻し、Phase 3.0からやり直す
4. `CATEGORY` と `NEXT_ACTION` をRun Logに、次のtaskでも役立つ知見をImplementation Notesに残す
