---
name: github-issue-resolve
description: GitHub issueを起点に、調査から実装、PR作成までを一気通貫で実行するSkill。「#N を解決して」「issueから実装してPRまで」のような複合依頼に使う。
allowed-tools: Task, Read, Write, Glob, Grep, Bash(gh:*), Bash(git:*), Bash(jq:*), Bash(cd:*), Skill(git-commit), Skill(github-pr-create)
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

実装とレビューはSubAgentへ任せ、メイン会話が構造化ブロックをパースして仲介する。SubAgentは毎回新規起動し、差し戻し時も継続しない(失敗試行の履歴は持ち込まず`REMEDIATION`など修正に必要な情報だけ渡す)。

- **implementer** ([templates/implementer-prompt.md](templates/implementer-prompt.md)): 1タスクを実装・検証し`## Status Report`を返す
- **reviewer** ([templates/reviewer-prompt.md](templates/reviewer-prompt.md)): 敵対的にレビューし`## Review Verdict`を返す

model選択はグローバル指示の指針を最優先する。無ければメイン会話と同等を既定とし、機械的な定型作業に限りimplementerへ軽量モデルを使ってよい(reviewerはimplementerと同等以上)。

実装前にmanifest・タスクランナー・CI設定・READMEから正規の検証コマンド(`TEST_COMMANDS` / `LINT_COMMANDS` / `BUILD_COMMANDS`)を洗い出す(自動化で使われているものを優先)。

Phase 3の制約:

- `git reset --hard`などの破壊的リセットをしない
- commit・push・PR作成はPhase 4までしない
- SubAgentの完了主張を検証代わりにせず、構造化フィールドとreviewer・最終検証の結果だけで判定する

#### Phase 3.1: タスクごとのイテレーション

1タスク = 1イテレーションで順に処理する(複数タスクをまとめない)。完了後は「タスクID: 結果、変更ファイル数」の1行サマリだけ保持する。

1. **implementer起動**: テンプレートへ`<worktree-path>`・base/作業branch・issue要約・担当タスクと受け入れ基準・実装方針・関連検証コマンド・これまでのImplementation Notesを渡して起動する
2. **STATUS処理**: `## Status Report`の`- STATUS:`だけをパースする(欠損・曖昧なら1回だけ再要求し本文から推測しない)
   - `READY_FOR_REVIEW` → 3へ
   - `NEEDS_CONTEXT` → `MISSING`の不足情報を補って1回だけ再起動(未解決なら中止しPhase 1と同じ形式で質問)
   - `BLOCKED` → 中止し`BLOCKER`と`BLOCKER_REMEDIATION`を報告
3. **reviewer起動**: テンプレートへタスク文脈・検証コマンド・Status Report(参照用)を渡して起動する
4. **VERDICT処理**: `## Review Verdict`の`- VERDICT:`だけをパースする(欠損時は1回だけ再要求)
   - `APPROVED` → タスク完了、次タスクへ
   - `REJECTED` → `REMEDIATION`と`FINDINGS`を添えてimplementerを再起動(同一タスク最大2周。超過時は未解決指摘を報告して中止)
5. タスク横断の有用な発見はImplementation Notesへ1行記録し後続のimplementerへ渡す

#### Phase 3.2: 最終検証

全タスク完了後、SubAgentへ全検証コマンドの実行を依頼し、コマンド・exit code・失敗内容を報告させる(検証コマンドが無いrepoはスキップしPhase 5で明記)。失敗時は原因タスク(特定不能なら検証修復タスク)としてimplementerへ差し戻す(最大2周、未収束なら中止)。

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
