---
name: github-pr-fix
description: >-
  PRのレビューコメント対応・コンフリクト解消・CI失敗の修正を自動検出し、専用git worktree内でまとめて対応するSkill。
  ユーザーが「レビューコメント来てるよ」「レビューコメントきてるよ」「レビューコメントに対応して」「レビューが返ってきたので直して」「PRの指摘を確認して」「PRの問題を全部直して」「PRをまとめて修正して」のように、PRへのレビュー指摘の報告・対応やPR全体の修正を依頼したときに使うこと。
  コンフリクト解消だけ、CI修正だけの依頼には使わない(git-fix-conflict / github-fix-ciを使う)。
allowed-tools: Skill, Write, Bash(git:*), Bash(wt:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(bash:*)
---

# GitHub PR Fix

PRのコンフリクト・CI失敗・未対応レビューコメントを検出し、専用Git worktree内で該当するサブSkill(`git-fix-conflict` / `github-fix-ci` / `github-resolve-pr-comment`)だけを順に実行してPR head branchへ反映するSkill。

元の作業ツリーでは、PR情報の取得とworktree作成以外のファイル編集・commit・pushを一切行わない。

## Arguments

- `PR number` (Optional): 修正するPR番号。省略時は現在のブランチに紐づくPR

## 手順

### 1. 事前チェックと専用worktree作成

1. 対象PR、`owner/repo`、`baseRefName` / `headRefName` / `headRepositoryOwner` / `isCrossRepository` を取得する。PRが無い場合や、cross repository PRでhead repositoryへpushできない場合は理由を報告して中止する。
2. push先 `<push-remote>` を決める(同一repoなら `origin`、cross repository PRなら `origin` の形式に合わせたhead repositoryのURL)。
3. PRのタイトルと本文から言語を1回だけ検出し(曖昧なら英語)、すべてのサブSkillと最終サマリーに引き継ぐ。
4. 専用branch `pr-fix/<number>` が既にあれば中止する。保存先はWorktrunkの設定に従い、作成失敗時は既存のworktreeに触れずエラーを報告して中止する。
5. PR headとbase branchをfetchしてworktreeを作る。`git worktree list --porcelain` で `branch refs/heads/pr-fix/<number>` に対応する絶対パスを `<worktree-path>` とし、その `HEAD` が `refs/pr-fix/<number>/head` のSHAと一致することを確認する。以降の操作はすべて `<worktree-path>` 配下で行う。

   ```bash
   git fetch origin +pull/<number>/head:refs/pr-fix/<number>/head
   git fetch origin +<base-ref-name>:refs/pr-fix/<number>/base
   wt switch --create pr-fix/<number> --base refs/pr-fix/<number>/head --no-cd
   ```

### 2. 問題の検出 (並列)

`<worktree-path>` をcwdにし、PR番号を明示して次の3つを並列に検出する。

- **コンフリクト**: `mergeable == CONFLICTING` のときのみ対象(`MERGEABLE` / `UNKNOWN` はスキップ)。
- **CI失敗**: `FAILURE` / `CANCELLED` / `TIMED_OUT` のcheckがあるときのみ対象(すべて実行中ならステータス報告のみ)。
- **未対応レビューコメント**: 次のどちらかに該当するときのみ対象。
  - [`scripts/fetch_review_threads.sh`](scripts/fetch_review_threads.sh) の `--only-unresolved` が1件以上(review全体のstateだけで判定しない)。
  - 認証ユーザー以外のreview summary body(`APPROVED`以外で本文あり)またはPR-level issue commentに、後続commitや認証ユーザーのコメントで未対応の依頼・質問がある。

### 3. サブSkillの実行

検出された問題だけに対し、次の順で `<worktree-path>` をcwdとしてサブSkillをSkill toolで呼ぶ。前のステップが失敗しても後続は試みる。大きな変更の前にはユーザーへ確認する。

1. コンフリクト: Skill toolで `git-fix-conflict` を呼び、完了後に `mergeable` を再確認する。
2. CI失敗: Skill toolで `github-fix-ci` を呼ぶ。
3. レビューコメント: 必ずSkill toolで `github-resolve-pr-comment` を呼び、コード修正・pushだけでなく**全未解決inline threadへの返信投稿まで完了させる**(チャット報告だけで終えない)。完了後、unresolved 数の差分と返信投稿件数を確認する。

各サブSkillには次の引き継ぎ制約を明示する: PR番号、作業ディレクトリ `<worktree-path>`、修正対象 `<head-ref-name>`、base `<base-ref-name>`、検出言語、worktree外を編集しないこと、pushは `git push <push-remote> HEAD:<head-ref-name>` で行うこと。

### 4. 最終確認とPR本文の更新

1. `<worktree-path>` で未commit変更と未pushのcommitを確認し、未pushがあれば `git push <push-remote> HEAD:<head-ref-name>` で反映する。未commit変更が残っていれば該当サブSkillの失敗として報告する。
2. `git rev-parse HEAD` が `refs/pr-fix/<number>/head` と同じ(未push)ならPR本文更新を飛ばす。
3. pushがあれば `gh pr view <number> --json body --jq '.body'` と `gh pr diff <number>` を確認し、修正で事実と合わなくなった記述と、本文に無い新しい挙動変更・検証結果だけを書き換えた全文を `/tmp/pr-body-<number>.md` に出す(既存の見出し・文体・他の記述は保ち、修正の経緯は書かない。該当が無ければ更新しない)。
4. PR作成者が認証ユーザーと同じ場合だけ `gh pr edit <number> --body-file /tmp/pr-body-<number>.md` で更新し、再取得して一致を確認する。他人のPRなら更新せず、変更前後の案を最終サマリーに載せる。

### 5. 最終サマリーとクリーンアップ

1. 検出言語のテンプレート([EN](references/summary_template.md) / [JA](references/summary_template_ja.md))で最終サマリーを出力する。「対応内容」には検出した問題とPR本文更新結果だけを載せ、その下に呼び出した各サブSkillの報告全文を呼び出し順に載せる。
2. 正常完了・`git -C <worktree-path> status --porcelain` が空・かつ `git merge-base --is-ancestor <local-head-sha> <latest-pr-head-sha>` が終了コード0のときだけ、今回作ったリソースを片付ける(エラー、中止、未commit/未push、確認失敗があれば残してパスと理由を報告する)。
   - worktree外から `wt remove --foreground --no-delete-branch <worktree-path>`(`--force` を付けない)
   - 成功後のみ `git branch -d pr-fix/<number>` と `git update-ref -d` で `refs/pr-fix/<number>/head`・`refs/pr-fix/<number>/base` を削除
   - 削除の失敗や承認拒否はそのまま報告し、force・再帰削除・別手段で迂回しない。親ディレクトリや他のworktreeは触らない。
