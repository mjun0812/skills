---
name: git-fix-conflict
description: Gitのコンフリクトを解消する。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(rg:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(test:*), Bash(make:*), Bash(npm:*), Bash(pnpm:*), Bash(yarn:*), Bash(go:*), Bash(cargo:*), Bash(uv:*)
---

# git-fix-conflict

進行中の操作(merge / rebase / cherry-pick / revert / `am` / `apply`)のコンフリクト、または指定されたPR (省略時は現在のbranchのPR)とbaseのコンフリクトを解消する。引数`--dry-run`があれば何も変更せず、コンフリクトするファイルと解消方針の案だけを示す。

## 1. 対象を決める

- `github-pr-fix`から渡されたworktreeとpushコマンドがあればそれを使い、worktreeの外は編集しない。
- `git status`と`git diff --name-only --diff-filter=U`で進行中の操作と未解決ファイルを確認する。
  - 未解決ファイルがあれば、新規にmergeやrebaseを開始せず、その進行中の操作を完了させる。
  - 未解決ファイルが無く、対象PRが`CONFLICTING`ならPRのbase branchをmergeする対象にする。単独で`PR番号`が指定され現在のbranchがそのPRと異なるときは、現在の作業ツリーを上書きせず別のworktreeで対象PRを扱う。
  - 進行中の操作もPRのコンフリクトも無ければ、コンフリクトが無い旨を報告して終える。

## 2. コンフリクトを確認して解消する

- 進行中の操作は無く、PRが`CONFLICTING`なら、originからfetchしてbase branchを特定する。
  - 通常時: `git merge origin/<base-branch>`で開始する(新規にrebaseを開始しない)。
  - `--dry-run`時: 作業ツリーを変えずに`git merge-tree --write-tree --name-only HEAD origin/<base-branch>`で検出し(別PRならfetchしたPRのheadを使う)、コンフリクト一覧と解消方針の案だけを示して終える。進行中の操作中でも、`--dry-run`なら編集・`git add`・commit・pushを行わず案だけを示す。
- 両側の変更意図を踏まえて解消する。`HEAD (ours)`と`theirs`の意味は操作で入れ替わる(mergeでは`HEAD`を現在branch・`theirs`を取り込む側、rebaseやcherry-pickでは`HEAD`を適用先・`theirs`を再適用中のcommitとみなす)。
- 両側の設計が両立しないときは、該当するファイルと両側の違いを示して、どちらにするかをユーザーに聞く。
- 解消したファイルを`git add`し、操作ごとに完了させる。
  - merge: PRのタイトルと本文(PRが無ければ直近のcommit、曖昧なら英語)に合わせた言語でmerge commitを作る(`merge: resolve conflicts with <branch>` / `merge: <branch>とのコンフリクトを解消`)
  - rebase / cherry-pick / revert / am: 対応する`--continue`を実行する
  - apply: stageまで行い、必要な場合だけcommitする

## 3. 検証・push・報告

- repositoryのテスト・lint・buildを実行し、失敗したら該当箇所の解消を見直す。
- PR branchへの反映が必要なときだけpushする(進行中のローカル操作を勝手にpushしない)。rebaseなどで履歴を書き換えた場合は、進行中だった操作を終えた場合も含め、push先と`git push --force-with-lease`を示して承認を得てから実行する(`--force`は使わない)。
- 依頼の言語に合わせて[日本語の報告書式](references/summary_template_ja.md)か[英語の報告書式](references/summary_template.md)を使う。ほかの言語なら列名と項目名を訳す。
