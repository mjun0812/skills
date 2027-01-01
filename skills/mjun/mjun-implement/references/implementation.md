# 実装と検証

## SubAgentへの受け渡し

実装の前に、受け渡し用のディレクトリ`<run-dir>` (`<repo-root>/.mjun/runs/<branch>/`) を作る。

```bash
zsh <skill-dir>/scripts/prepare_run.sh [--defer "<本文にない依頼>"] <repo-root> <worktree> <source> <検証コマンド>...
```

- `<検証コマンド>`はrepositoryの自動化から拾ったtest、lint、build、smokeのコマンド。`.mjun/lint/`があれば、`zsh <skill-dir>/../mjun-rule-lint/scripts/run_local_lint.sh <worktree> <base>`も渡す。
- `## 完了条件`のchecklistが無い設計docでは、受け入れ基準を1行に1件書いたファイルを`--conditions <file>`で渡す。contractに無い条件は足さない。

SubAgentには、親と同等以上のモデルを使う。起動promptには、パスとその回の差分だけを書く。

```text
mjun-implementの<role>として作業する。役割と手順は <run-dir>/<role>-prompt.md、全roleに共通の約束は <run-dir>/common.md に従う。
- worktree: <絶対パス> (base: <base>、branch: <branch>)
- contract: <run-dir>/contract.md
- 種類の観点: <run-dir>/kind-<kind>.md (briefのreviewerだけ)
- 作業の状況: <run-dir>/progress.md (verifierは <run-dir>/verify.md)
<その回の差分: 周回、直す前のcommit、確かめる完了条件の番号、失敗の要約、ログのパスなど>
```

応答の構造化ブロックが欠けていれば、1回だけ出し直させる。`NOT_RUN`は推測で埋めず、親が確かめる。

## 実装と全チェック

1. `<skill-dir>/../mjun-principles/SKILL.md`の索引から作業に合う原則を選び、その本文を読む。briefなら`<run-dir>/kind-<kind>.md`も読む。
2. 実装しながら、完了条件ごとの検証コマンドを`<run-dir>/checks.txt`の末尾に足す。`# <完了条件の番号>` (複数なら`# 3, 4`) の行のすぐ次に、1行でコマンドを書く。
   - 自動で確かめられない完了条件は`review-only`とし、理由、満たしているコード、手動で確かめる方法を控える。
   - 変更するファイルが`AGENTS.md`や`CLAUDE.md`の規約に反していれば、振る舞いを変えない範囲で直す。
   - 完了条件を満たすために範囲外の変更が必要なら、[行き詰まったときの手順](recovery.md)に従い、`debugger`に原因を確かめさせてからユーザーに聞く。
3. 次を実行する。以降、これを**全チェック**と呼ぶ。`<name>`は`implement`にする。

   ```bash
   zsh <skill-dir>/scripts/full_checks.sh <worktree> <run-dir> <name> <base>
   ```

   - 終了コード1: 失敗したログを読んで直す。無関係に見えるテストだけが落ちたら単独で2回まで再実行し、単独で成功し、かつ変更ファイルを通らないと示せる場合に限り、flakyとして`progress.md`の`## Implementation Notes`に記録して進む。
   - 終了コード3: 検証コマンドの無い完了条件が`review-only`だけで、消えたチェックに完了条件上の理由があれば進む。そうでなければ`checks.txt`を補う。期待値を実装に合わせて弱めない。
   - 同じ原因で2回直しても通らないか、完了条件を満たせなければ、[行き詰まったときの手順](recovery.md)で新しいSubAgentに原因を調べさせる。範囲外の処理が原因と見えるときも、`PARTIAL`を決める前に調べる。

4. `<run-dir>/progress.md`の`## 実装の記録`に、`kind-<kind>.md`が求める証拠、`review-only`の内容、変えたチェックとその理由、範囲外で見つけた懸念を書く。
5. `<run-dir>/commit-message.txt`にcommit messageを書く。sourceで決まっていた判断も含め、本文に「採らなかった案」と「採ると何が困るか」を対で書く。バグ修正なら原因の処理と発生条件を示す。一緒に直した規約違反も書いてcommitする。

   ```bash
   zsh <skill-dir>/scripts/commit_checked.sh [--review-only <番号,...>] <worktree> <run-dir> <run-dir>/commit-message.txt
   ```

6. briefなら、末尾の`## Run Log`に1行足す。行頭の`implement`と`review`はbriefの`kind`によらず変えない。

   ```text
   - implement: result=done | review-only=1
   - implement: debug=LOGIC_ERROR→RETRY | result=partial | unmet=[7: 外部APIの認証情報が無い]
   - review: rounds=2 | reject=[空の一覧を渡すと落ちる] | fixes=2 | verify=reviewer 9 | validation=GO | base-sync=CLEAN
   ```
