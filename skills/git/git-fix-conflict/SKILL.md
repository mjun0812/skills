---
name: git-fix-conflict
description: Git/GitHubのmerge、rebase、cherry-pick、revert、apply、PRなどで発生したコンフリクトを検出して解消するSkill。ユーザーが「コンフリクトを直して」「マージコンフリクトを解消して」のように依頼したら使うこと。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(rg:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(test:*), Bash(make:*), Bash(npm:*), Bash(pnpm:*), Bash(yarn:*), Bash(go:*), Bash(cargo:*), Bash(uv:*)
---

# Resolve Git Conflicts

## Arguments

- `--dry-run`: 検出したコンフリクト一覧と解消方針の提案だけを返し、ファイル編集・`git add`・commit・pushを一切行わない

## 手順

### 1. 対象と出力言語の判定

1. `git status`と`git diff --name-only --diff-filter=U`で進行中の操作と未解決ファイルを確認し、必要なら現在ブランチのPR情報を取得する:
   - 未解決ファイルあり → 進行中の操作(merge / rebase / cherry-pick / revert / apply / am)を継続する。新規にmergeやrebaseを開始しない
   - 未解決ファイルなし、かつPRが`mergeable == CONFLICTING` → PR base branchのmergeを対象にする
   - いずれもなし → 「コンフリクトは検出されませんでした」と報告して終了する
2. 出力言語を決める(commit messageと報告に使う):
   - PRあり → PRのタイトルと本文から判定
   - PRなし → ユーザーの依頼言語と直近コミットメッセージから判定
   - 曖昧なら英語

### 2. コンフリクトの開始と確認

- 進行中の操作がなくPRの状態が`CONFLICTING`ならoriginからfetchしてbase branchを特定する:
  - 通常時: `git merge origin/<base-branch>`で開始する(新規にrebaseを開始しない)
  - `--dry-run`時: mergeせず`git merge-tree --write-tree --name-only HEAD origin/<base-branch>`で非破壊的に検出する
- 未解決ファイルとコンフリクト箇所を確認する
- `--dry-run`指定時はここでコンフリクト一覧と解消方針だけ提示して終了する

### 3. 解消と完了処理

1. 両側の変更意図を踏まえて各コンフリクトを解消する:
   - **HEAD (ours)** と**theirs**は操作で入れ替わる。merge中はHEADを現在ブランチ・theirsをbase branchとし、rebase・cherry-pick中はHEADを適用先(base側)・theirsを再適用中のcommitとみなす
   - 大きなファイルやアーキテクチャ変更など複雑なコンフリクトは、箇所を示してユーザーに判断を求める
2. 解消したファイルを`git add`し、進行中の操作を完了させる:
   - merge: 検出言語でmerge commitを作成(英語: `merge: resolve conflicts with <base-branch>`、日本語: `merge: <base-branch>とのコンフリクトを解消`)
   - rebase / cherry-pick / revert / am: 対応する`--continue`を実行
   - apply: stagingまで行い、必要な場合だけcommitする

### 4. 検証・push・報告

1. リポジトリのテスト・lint・buildを実行する。失敗したら該当箇所の解消を見直す
2. PR branchへ反映する必要がある場合は`git push`する。rebaseなどで履歴が書き換わっている場合は事前にユーザーへ確認し、`--force`ではなく`git push --force-with-lease`を使う
3. 検出言語のテンプレートで結果を報告する:
   - English: [`references/summary_template.md`](references/summary_template.md)
   - Japanese: [`references/summary_template_ja.md`](references/summary_template_ja.md)
