---
name: git-fix-conflict
description: Git/GitHubのmerge、rebase、cherry-pick、revert、apply、PRなどで発生したコンフリクトを検出して解消するSkill。ユーザーが「コンフリクトを直して」「マージコンフリクトを解消して」のように依頼したら使うこと。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(rg:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(test:*), Bash(make:*), Bash(npm:*), Bash(pnpm:*), Bash(yarn:*), Bash(go:*), Bash(cargo:*), Bash(uv:*)
---

# Gitのコンフリクト解消

## 対象の決定

現在のbranch、`git status`、進行中の操作、`git diff --name-only --diff-filter=U`を確認する。必要に応じて現在のPRを調べる。

- 未解決ファイルがあれば進行中の操作を継続する。新たなmergeやrebaseは始めない。
- 操作中でなく、PRが`mergeable == CONFLICTING`なら、base branchを特定し、originからfetchする。通常は`git merge origin/<base-branch>`で開始する。`--dry-run`では代わりに`git merge-tree --write-tree --name-only HEAD origin/<base-branch>`で検出する。
- 競合がなければ「コンフリクトは検出されませんでした」と報告して終了する。

commitと報告の言語はPRのタイトルと本文から決める。PRがなければ依頼と直近のcommitに合わせ、不明なら英語にする。

## 解消

1. 各ファイルの競合箇所を表示し、両側の意図を調べる。mergeではoursが現在のbranch、theirsが取り込む側。rebase・cherry-pickではoursが適用先、theirsが再適用中のcommit。
2. **`--dry-run`ならファイル一覧と解消案だけを返して終了する。編集・stage・commit・pushはしない。**
3. 大きなファイルやアーキテクチャ変更など複雑な競合では、該当箇所を示してユーザーの判断を求める。両側の意図を踏まえて解消し、判断理由を説明する。
4. `git add <resolved-files>`の後、進行中の操作を完了する。
   - mergeはmerge commitを作る。
   - rebase、cherry-pick、revert、amは`git <操作> --continue`を実行する。
   - applyはstageまでとし、必要な場合だけcommitする。
5. リポジトリのテスト・lint・buildを実行する。失敗時は該当する解消内容を見直して再検証する。
6. PR branchに反映する必要があれば`git push`する。履歴を書き換えた場合は必ずpush前にユーザーへ確認し、必要な場合だけ`--force-with-lease`を使う。`--force`は禁止。
7. [英語](references/summary_template.md)または[日本語](references/summary_template_ja.md)のテンプレートで報告する。
