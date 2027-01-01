---
name: mjun-implement
description: brief (`.mjun/briefs/`) や設計docのとおりに実装し、PRやmergeまで進める。SubAgentやworkerがこのスキルを使えるのは、親が`mjun-implement`を名指ししたときだけ。
allowed-tools: Task, Read, Write, Edit, Glob, Grep, Bash(gh:*), Bash(git:*), Bash(jq:*), Bash(cd:*), Bash(cat:*), Bash(ls:*), Bash(shasum:*), Bash(zsh:*), AskUserQuestion, Skill(git-commit), Skill(github-pr-create), Skill(github-resolve-pr-comment), Skill(mjun-start), Skill(mjun-review-loop)
---

# mjun-implement

briefか設計docを実装し、独立したレビューを通して、選ばれた操作 (PR作成、local commit、fast-forward merge) まで行う。実装、確認、commit、修正はメイン会話 (以下、親) が行い、レビュー、実物の検証、原因調査は、実装に関わっていない新しいSubAgentに任せる。

`<skill-dir>`は、このSKILL.mdのディレクトリを指す。各scriptの使い方は、冒頭のコメントにある。

## 守ること

- 引き受ける単位はsourceの本文。設計変更の依頼は同じメッセージにあっても次の作業として保留する。
- コード、テスト名、commit message、PRに、`.mjun/`のパス、完了条件の番号、「briefによると」のような言及を書かない。
- 親が独立したレビューを手配する。自己レビューで代用しない。結果を受け取るまでpush、PR作成、mergeは行わない。`--pr`と`--pr-review`を併用するときだけ、先にpushしてPRを作る。
- 破壊的なリセットはしない。

## 引数

- `source` (必須): 次のどれか。frontmatterを除いた本文をcontractと呼ぶ。
  - `.mjun/briefs/<slug>.md`: brief。frontmatterの`kind` (`bug`、`refactor`、`perf`、`feature`) で、実装とレビューの観点が変わる
  - Issue番号かURL: `.mjun/briefs/`から、`status: active`で`Source: #<番号>`を持つbriefを探す。複数あれば選んでもらう
  - ほかのMarkdownのパス: 設計doc
- `--pr` / `--no-pr` / `--merge`: 実装後の操作
- `--external-review`: `reviewer`の代わりに、`mjun-review-loop`で別のagentにレビューさせる。依頼文が同じことを求めているときも有効
- `--pr-review`: `reviewer`の代わりに、PRを自動でレビューするbotの指摘に対応する。`--pr`のときだけ有効で、それ以外では`reviewer`を使い、そう伝える

使えるbriefも設計docも無ければ、依頼内容かIssue番号を添えて、Skill toolで`mjun-start`を呼んで終える。

## 1. 内容を確かめる

1. sourceを読む。base branchはdefault branchとし、呼び出し元が別のbranchに積んだworktreeだと伝えていれば、そのbranchにする。briefの参照と更新には、メインrepository (`<repo-root>`) の絶対パスを使う。
2. 次のどれかに当たれば、進める前にユーザーに聞く。
   - 方針を決める情報が、コードを調べても足りない。足りない項目を挙げる。
   - 本文に、未決の要確認事項が残っている。一覧で示す。
   - `Source: #N`のIssueがclosedになっている。
3. 依頼された機能ごとに、根拠となるcontractの一節を探す。本文にない機能があれば、先にsourceへの追記が必要だと伝え、`prepare_run.sh`の`--defer`にまとめて渡す。sourceは書き換えず、本文の範囲だけを実装してcommitで止める(`--no-pr`)。
4. 実装後の操作が決まっていなければ、`AskUserQuestion`で「PRを作る」「commitで止める」「baseへmergeする」から選んでもらう。GitHubのremoteが無ければ、PRの選択肢を出さない。
5. 実装する項目を短く示し、確認を取らずに進む。

コメント、commit、PRは、repositoryで使われている言語で書く。

## 2. worktreeを作る

起動した場所が、base branchではないbranchの、未commitの変更が無いlinked worktreeなら、それを使う。それ以外では、base branchから新しいbranchと専用のworktreeを作る。

- branch名は`<type>/<slug>`とし、`Source: #N`があれば`<type>/<N>-<slug>`にする。`<type>`は`fix` (bug)、`refactor`、`perf`、`feat` (それ以外)、`<slug>`は40文字以内の英語のkebab-caseにする。
- worktreeに`.mjun`が無ければ、`ln -s <repo-root>/.mjun <worktree>/.mjun`を張る。
- `<repo-root>/.mjun/verify/README.md`が無ければ、`git worktree add --detach <worktree>-verify <base>`で検証用のworktreeを作って`.mjun`のsymlinkを張り、`verify-author`を起動する。完了は待たない。起動promptには、`<skill-dir>/templates/verify-author-prompt.md`の絶対パス、作業ディレクトリ、証拠の置き場`<repo-root>/.mjun/evidence/<branch>/verify-author/`、一時データの置き場`<run-dir>/verify-author/`を書く。

## 3. 実装する

### SubAgentへの受け渡し

実装の前に、受け渡し用のディレクトリ`<run-dir>` (`<repo-root>/.mjun/runs/<branch>/`) を作る。

```bash
zsh <skill-dir>/scripts/prepare_run.sh [--defer "<本文にない依頼>"] <repo-root> <worktree> <source> <検証コマンド>...
```

- `<検証コマンド>`は、repositoryの自動化から拾ったtest、lint、build、smokeのコマンド。`.mjun/lint/`があれば、`zsh <skill-dir>/../mjun-rule-lint/scripts/run_local_lint.sh <worktree> <base>`も渡す。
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

### 実装と全チェック

1. `<skill-dir>/../mjun-principles/SKILL.md`と、briefなら`<run-dir>/kind-<kind>.md`を読む。
2. 実装しながら、完了条件ごとの検証コマンドを`<run-dir>/checks.txt`の末尾に足す。`# <完了条件の番号>` (複数なら`# 3, 4`) の行のすぐ次に、1行でコマンドを書く。
   - 自動で確かめられない完了条件は`review-only`とし、理由、満たしているコード、手動で確かめる方法を控える。
   - 変更するファイルが`AGENTS.md`や`CLAUDE.md`の規約に反していれば、振る舞いを変えない範囲で直す。
   - 完了条件を満たすために範囲外の変更が必要なら、[references/recovery.md](references/recovery.md)に従い、`debugger`に原因を確かめさせてからユーザーに聞く。
3. 次を実行する。以降、これを**全チェック**と呼ぶ。`<name>`は`implement`にする。

   ```bash
   zsh <skill-dir>/scripts/full_checks.sh <worktree> <run-dir> <name> <base>
   ```

   - 終了コード1: 失敗したログを読んで直す。変更と無関係なテストが落ち、単独では通るなら、flakyとして記録して進む。
   - 終了コード3: 検証コマンドの無い完了条件が`review-only`だけで、消えたチェックに完了条件上の理由があれば進む。そうでなければ`checks.txt`を補う。期待値を実装に合わせて弱めない。
   - 同じ原因で2回直しても通らないか、完了条件を満たせなければ、[references/recovery.md](references/recovery.md)の手順で新しいSubAgentに原因を調べさせる。範囲外の処理が原因と見えるときも、`PARTIAL`を決める前に調べる。

4. `<run-dir>/progress.md`の`## 実装の記録`に、レビューする人に要ることを書く: `kind-<kind>.md`が求める証拠、`review-only`の内容、変えたチェックとその理由、範囲外で見つけた懸念。
5. `<run-dir>/commit-message.txt`にcommit messageを書く。sourceで決まっていた判断も含め、本文に「採らなかった案」と「採ると何が困るか」を対で書く。バグ修正なら原因の処理と発生条件を示す。一緒に直した規約違反も書いてcommitする。

   ```bash
   zsh <skill-dir>/scripts/commit_checked.sh [--review-only <番号,...>] <worktree> <run-dir> <run-dir>/commit-message.txt
   ```

6. briefなら、末尾の`## Run Log`に1行足す。行頭の`implement`と`review`は、briefの`kind`によらず変えない。

   ```text
   - implement: result=done | review-only=1
   - implement: debug=LOGIC_ERROR→RETRY | result=partial | unmet=[7: 外部APIの認証情報が無い]
   - review: rounds=2 | reject=[空の一覧を渡すと落ちる] | fixes=2 | verify=reviewer 9 | validation=GO | base-sync=CLEAN
   ```

## 4. レビューから片付けまで

[references/validation-and-delivery.md](references/validation-and-delivery.md)を読み、レビュー、選ばれた操作、報告、片付けまで行う。途中で終えるときも、報告と片付けは行う。最終報告には`git diff --shortstat <base>...HEAD`で確認した変更規模、見送った要求と理由、未検証の項目を人が確かめる手順を含める。
