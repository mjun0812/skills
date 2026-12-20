---
name: github-fix-ci
description: CIのステータスを確認し、失敗を分析して自動修正するSkill。ユーザーが「CIを直して」「CIが落ちているので修正して」のように依頼したら使うこと。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(head:*), Bash(tail:*)
---

# CI ステータス確認と失敗修正

## 引数

- `PR number`(任意): 確認するPR番号
- `--no-commit`(任意): ファイル修正だけ行い、commit・pushをスキップする
- `--dry-run`(任意): 失敗分析と修正方針の提示までで終了し、ファイル編集・commit・pushを一切しない

## 手順

### 1. モードと言語の判定

1. 動作モードを決める
   - PR番号指定あり、または現在ブランチに紐づくPRあり → **PRモード**
   - PR無し → **リポジトリモード**(commit・pushしない)
2. PRモードでは次を取得する
   - head情報: `gh pr view <number> --json headRefName,headRefOid,title,body`
   - 出力言語: PRのタイトルと本文から判定(曖昧なら英語)。commit messageと報告に使う

### 2. CI確認と失敗ログの取得

1. `gh pr checks`で全チェックの状態を確認する
   - すべて成功 → 報告して終了
   - 実行中のチェックが残っている → 状態を報告して終了(待機・確認はしない)
2. PRモードではhead commit SHAに一致するworkflow runだけを対象にし、古いrunを除外する:

   ```bash
   gh run list --branch <headRefName> --commit <headRefOid> \
     --json databaseId,name,headSha,status,conclusion,workflowName
   ```

   複数runが残る場合は失敗したcheck名に対応するrunを優先する。対応が曖昧なときは最新runだけを採用し、別runのログを根拠に修正しない

3. `gh run view <run-id> --log-failed`で失敗ログを取得し、原因と対象箇所を特定する

### 3. 修正

- `--dry-run`指定時は原因分析と修正方針を提示して終了する
- フレーキーテストの疑い・環境要因(シークレット不足・権限など)はコード修正せず報告する。修正方針が不明確または高リスクならユーザーへ確認する
- それ以外は原因を直して手元で関連チェックを実行して確認する(複数失敗はビルド → テストなど依存順に直す)

### 4. commit・pushと報告

- **PRモード(`--no-commit`以外)**: 今回修正したファイルだけを`git add <file>`でステージングし(無関係な変更やuntracked fileを含めない)、検出言語でcommit(`fix: resolve CI failures - <brief description>` / `fix: CI失敗を修正 - <簡潔な説明>`)して`git push`する。修正内容とpush結果を報告する
- **リポジトリモード・`--no-commit`**: 修正内容を報告し、commit・pushはユーザーへ委ねる
