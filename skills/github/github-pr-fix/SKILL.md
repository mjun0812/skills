---
name: github-pr-fix
description: >-
  PRのレビューコメント対応・コンフリクト解消・CI失敗の修正を自動検出し、専用git worktree内でまとめて対応するSkill。
  ユーザーが「レビューコメント来てるよ」「レビューコメントきてるよ」「レビューコメントに対応して」「レビューが返ってきたので直して」「PRの指摘を確認して」「PRの問題を全部直して」「PRをまとめて修正して」のように、PRへのレビュー指摘の報告・対応やPR全体の修正を依頼したときに使うこと。
  コンフリクト解消だけ、CI修正だけの依頼には使わない(git-fix-conflict / github-fix-ciを使う)。
allowed-tools: Skill, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(bash:*)
---

# GitHub PR Fix

PRのコンフリクト・CI失敗・未対応レビューコメントを検出し、専用git worktree内で該当するサブSkillだけを順に実行してPR head branchへ反映するSkill。元の作業ツリーでは、PR情報取得とworktree作成以外の編集・commit・pushを一切しない。

## Arguments

- `PR number` (任意): 対象PR番号(省略時は現在ブランチのPR)

## 手順

### 1. 事前チェックと専用worktree作成

1. 対象PR、`owner/repo`、`baseRefName` / `headRefName` / `headRepositoryOwner` / `isCrossRepository`を取得する。PRが無い、またはcross repository PRでhead repositoryへpushできない場合は中止する
2. push先`<push-remote>`を決める(同一repoなら`origin`、cross repositoryなら`origin`の形式に合わせたhead repository URL)
3. PRのタイトルと本文から言語を1回だけ検出し(曖昧なら英語)、全サブSkillと最終サマリーへ引き継ぐ
4. `pr-fix/<number>` branchが既にあれば中止する。作成失敗時は既存worktreeに触れず中止する
5. PR headとbase branchをfetchし、`refs/pr-fix/<number>/head`から`pr-fix/<number>` branchと専用worktree(`<worktree-path>`)を作り、HEADが一致することを確認する。以降はすべて`<worktree-path>`配下で作業する

   ```bash
   git fetch origin +pull/<number>/head:refs/pr-fix/<number>/head
   git fetch origin +<base-ref-name>:refs/pr-fix/<number>/base
   ```

### 2. 問題の検出(並列)

`<worktree-path>`をcwdにし、PR番号を明示して3つを並列検出する。

- **コンフリクト**: `mergeable == CONFLICTING`のみ(`MERGEABLE` / `UNKNOWN`は対象外)
- **CI失敗**: `FAILURE` / `CANCELLED` / `TIMED_OUT`のcheckがあるときのみ対象(すべて実行中なら報告だけ行う)
- **未対応レビューコメント**: 次のどちらかに該当するときのみ
  - [`scripts/fetch_review_threads.sh`](scripts/fetch_review_threads.sh)の`--only-unresolved`が1件以上(review全体のstateだけで判定しない)
  - 自分以外のreview summary body(`APPROVED`以外で本文あり)またはPR-level issue commentに、後続commitや自分のコメントで未対応の依頼・質問がある

### 3. サブSkillの実行

検出された問題だけに対し、`<worktree-path>`をcwdとして次の順にSkill toolで呼ぶ(前段が失敗しても後続は試みる。大きな変更前はユーザーへ確認する)。

1. コンフリクト: Skill toolで`git-fix-conflict`を呼び、完了後に`mergeable`を再確認する
2. CI失敗: Skill toolで`github-fix-ci`を呼ぶ
3. レビューコメント: Skill toolで`github-resolve-pr-comment`を呼び、指摘の妥当性検証と必要な修正・pushに加えて**全未解決inline threadへの返信投稿まで完了させる**。完了後にunresolved数の差分と返信投稿件数を確認する

各サブSkillへ渡す制約:

- PR番号、作業ディレクトリ`<worktree-path>`、修正対象`<head-ref-name>`、base `<base-ref-name>`、検出言語
- `<worktree-path>`外を編集しないこと
- pushは`git push <push-remote> HEAD:<head-ref-name>`を使うこと

### 4. 最終確認とPR本文の更新

1. `<worktree-path>`の未commit変更と未push commitを確認する。未pushがあれば`git push <push-remote> HEAD:<head-ref-name>`で反映し、未commit変更が残っていれば該当サブSkillの失敗として報告する
2. `git rev-parse HEAD`が`refs/pr-fix/<number>/head`と同じ(未push)ならPR本文更新を飛ばす
3. pushがあれば`gh pr view <number> --json body --jq '.body'`と`gh pr diff <number>`を確認し、事実と合わなくなった記述と本文に無い新しい挙動変更・検証結果だけを書き換えた全文を`/tmp/pr-body-<number>.md`へ書く(既存の見出し・文体・他記述は保ち、修正経緯は書かない。該当無しなら更新しない)
4. PR作成者が自分と同じ場合だけ`gh pr edit <number> --body-file /tmp/pr-body-<number>.md`で更新し、再取得して一致を確認する。他人のPRなら更新せず変更前後の案を最終サマリーへ載せる

### 5. 最終サマリーとクリーンアップ

1. 検出言語のテンプレート([EN](references/summary_template.md) / [JA](references/summary_template_ja.md))で最終サマリーを出す。「対応内容」には検出問題とPR本文更新結果だけを載せ、その下へ呼び出した各サブSkillの報告全文を順に載せる
2. 正常完了・`git -C <worktree-path> status --porcelain`が空・`git merge-base --is-ancestor <local-head-sha> <latest-pr-head-sha>`の終了コードが0のときだけ、今回作ったリソースを片付ける(それ以外は残してパスと理由を報告)
   - worktree外から強制削除せずworktreeだけ削除する
   - 成功後のみ`git branch -d pr-fix/<number>`と`git update-ref -d`で`refs/pr-fix/<number>/head`・`refs/pr-fix/<number>/base`を削除する
   - 失敗や承認拒否はforce・再帰削除・別手段で迂回せずそのまま報告する。親ディレクトリや他worktreeは触らない
