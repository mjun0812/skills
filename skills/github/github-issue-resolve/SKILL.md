---
name: github-issue-resolve
description: GitHub issueを起点に、調査から実装、PR作成までを一気通貫で実行するSkill。「#N を解決して」「issueから実装してPRまで」のような複合依頼に使う。
allowed-tools: Task, Read, Write, Edit, Glob, Grep, Bash(gh:*), Bash(git:*), Bash(jq:*), Bash(cd:*), Skill(git-commit), Skill(github-pr-create)
---

# GitHub Issue Resolve

GitHub issue番号を起点に、調査・実装・独立レビュー・commit・PR作成までを一気通貫で進めるSkill。元の作業ツリーは変更せず、commitとPR作成はSkill toolで`git-commit`と`github-pr-create`へ連結する。

## Arguments

- `issue` (必須): 対象issue番号(`#`省略可)
- `--draft` (任意): draft PRとして作成
- `--dry-run` (任意): Phase 1の調査と実装方針の提示までで停止し、worktree作成以降は一切実行しない

## Task

### Phase 1: 事前調査とタスク構築

1. 次を取得する
   - リポジトリ情報: `gh repo view --json defaultBranchRef,nameWithOwner --jq '{default: .defaultBranchRef.name, repo: .nameWithOwner}'`
   - 対象issue: `gh issue view <number> --json number,title,state,body,labels,assignees,comments,url`
   - 現在branchと既存worktree: `git branch --show-current` / `git worktree list --porcelain`
   - `state: CLOSED`なら「issue #Nは既にclosedです」と通知して中止する
2. 出力言語をissueのタイトルと本文から決める(主に日本語なら日本語、それ以外・曖昧なら英語)。issueコメントとPR作成へ使う
3. 本文・コメント・labelから受け入れ基準と合意事項を抽出し、コードで分かる事実は自分で調べる。方針判断に必須の情報が欠けていれば推測で補わず中止し、欠落項目ごとに選択肢か推奨案を添えて質問する
4. タスクキューを会話内で構築する(issueへ書き戻さない)
   - `- [ ]`形式のchecklistがあれば採用する(大きすぎる項目は分割、細かすぎる項目は統合可)
   - 無ければ独立に検証可能な振る舞いが複数ある場合だけ「1タスク = 1振る舞いの端から端」で分解し、それ以外は1タスクのままにする
   - 各タスクへ受け入れ基準を割り当て依存順に並べる
5. 実装方針とタスク一覧を簡潔に示し、確認を取らずPhase 2へ進む(`--dry-run`ならここで停止)

### Phase 2: worktreeの作成

1. branch名を決める: `<type>/<issue-number>-<slug>`(`<type>`はConventional Commits種別で判別不能なら`feat`、`<slug>`は英語kebab-caseで40文字以内。既存local branchと衝突時は末尾に`-2`, `-3`)
2. 最新のdefault branchから手順1のbranchと専用worktree(`<worktree-path>`)を作る。失敗時は既存worktreeに触れずエラー報告して中止する

### Phase 3: 実装とレビュー

実装と検証はメイン会話が`<worktree-path>`で行い、レビューだけを実装に関わっていないSubAgentへ任せる。

Phase 3の制約:

- `git reset --hard`などの破壊的リセットをしない
- commit・push・PR作成はPhase 4までしない

#### Phase 3.1: 実装

実装前にmanifest・タスクランナー・CI設定・READMEから正規の検証コマンド(test / lint / build)を洗い出す(自動化で使われているものを優先)。

タスクを依存順に1つずつ実装する。

1. テストスイートがあるリポジトリで振る舞いを追加・変更する場合は、先にテストを書き、変更前の失敗出力を控える
2. `CLAUDE.md`・`AGENTS.md`と既存パターンに従い、受け入れ基準を満たす最小限の変更をする。mock・stub・placeholder・TODOで止めない
3. 関係するテストを実行し、担当の受け入れ基準を1件ずつ確かめてから次のタスクへ進む

実装に必要な情報が欠けていると分かったら、中止してPhase 1と同じ形式で質問する。issueと規約やコードの現状が矛盾するときは、回避策を取らず中止して矛盾の内容を報告する。

#### Phase 3.2: 全検証

全タスクの実装後に、全検証コマンドを実行し、出力とexit codeをworktree外の一時ディレクトリへ保存する(検証コマンドが無いrepoはスキップしPhase 5で明記)。失敗は直して再実行し、同じ原因で2回直しても通らなければ中止して報告する。

#### Phase 3.3: レビュー

1. **reviewerの起動**: [templates/reviewer-prompt.md](templates/reviewer-prompt.md)の絶対パスを役割と手順として読ませ、次を渡して新規起動する。モデルと推論設定は、グローバル指示に指針があればそれに従い、無ければメイン会話と同等以上にする
   - `<worktree-path>`・base/作業branch
   - issue要約・全タスクの受け入れ基準・実装方針
   - Phase 3.2の出力の保存先
   - 実装の記録: 変更前のテスト失敗出力、追加したruntime依存・環境変数・設定前提、残る懸念
2. **判定**: `## Review Verdict`の`- VERDICT:`だけで判定する(欠損・曖昧なら同じreviewerへ1回だけ再要求し、本文から推測しない)
   - `APPROVED` → Phase 4へ
   - `REJECTED` → メイン会話が`FINDINGS`をまとめて直し、Phase 3.2の全検証を通す。同じreviewerを継続し、指摘ごとの対応と新しい出力の保存先を渡して再確認させる(継続できなければ、前回の`## Review Verdict`も渡して新規起動する)。差し戻しは2周までとし、超えたら未解決の指摘を報告して中止する

### Phase 4: commitとPR作成

作業ディレクトリを`<worktree-path>`へ切り替え、順に連結先skillを呼ぶ(手順を再実装しない)。

1. Skill toolで`git-commit`を呼び、worktree内の全変更をPhase 1の`language`でcommitする
2. Skill toolで`github-pr-create`を呼ぶ(`language`・`spec`にissue番号、指定があれば`--draft`を渡す)
3. `gh pr view <url> --json url,state,body`でPR状態と本文内の`Closes #<issue-number>`を確認し、無ければ`gh pr edit <url> --body-file <file>`で追記する。作成失敗時はworktreeを残して中止する

### Phase 5: 結果の表示

Issue(`#N`タイトル / URL)・Branch・PR URL・変更概要(`git diff --stat <base>..HEAD`のファイル数と増減行数)を表示する。

### Phase 6: worktreeクリーンアップ

対象はPhase 2で作ったworktreeとbranchだけ。エラー・中止・PR作成失敗・未commit変更・未push commitがあれば削除せずパス・branch名・理由を報告する。

1. 正常完了時だけ`git -C <worktree-path> status --porcelain`が空であること、および`git merge-base --is-ancestor <local-head-sha> <latest-pr-head-sha>`が終了コード0であることを確認する
2. worktree外から強制削除せずにworktreeを削除し、成功後だけ`git branch -d <branch-name>`を実行する(拒否されたら残す)
3. 削除失敗や承認拒否はforce・reset・clean・再帰削除で迂回せずそのまま報告する。親ディレクトリや他worktreeは触らない
