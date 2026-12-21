---
name: git-commit
description: 現在の変更を確認して、コミットするSkill。git commitを実行する際に使用する。
allowed-tools: Bash(git status:*), Bash(git add:*), Bash(git branch:*), Bash(git diff:*), Bash(git commit:*)
---

# git commit

変更内容を要約したConventional Commits形式のメッセージでcommitする。pushは行わない。

## Arguments

- `language`: コミットメッセージの言語(`ja`, `en`。デフォルト: `en`)

## 手順

1. 現在の変更を確認する: `git diff --cached`、`git diff`、`git status`、`git branch --show-current`。
   - staged・unstagedの変更がどちらも無ければ、コミット対象が無い旨を報告して終了する。
2. コミット単位を決める:
   - stagedの変更がある場合は、それだけを1つのコミットにする。追加でstageしない。
   - stagedの変更がない場合は、変更を論理単位に分けて単位ごとに1つのコミットにする:
     - 1つの目的(機能追加、バグ修正、リファクタリングなど)と、そのテスト・説明文書を1単位にする。
     - 単位の境界はファイルにする。1ファイルに複数単位の変更が含まれる場合や、複数単位が同じ共通変更に依存する場合は1つにまとめる。
     - 変更全体が1つの目的であれば1単位にまとめる。
3. コミットごとに、`language`で指定された言語のConventional Commitsメッセージを作る:
   - 1行目: `<type>: <description>` (スコープなし。typeは`feat` / `fix` / `docs` / `style` / `refactor` / `perf` / `test` / `build` / `ci` / `chore`など。破壊的変更は`type!:`またはフッター `BREAKING CHANGE:`を付ける)
   - 2行目: 空行
   - 3行目以降: 1行1変更の箇条書き。日本語は体言止め(ですます調禁止。例: `- ログイン失敗時のリトライ処理を追加`)、英語は命令形の断片(例: `- Add retry on login failure`)
4. 単位ごとに`git add <ファイル>` (staged済みの場合は不要)して`git commit -m "<メッセージ>"`を実行する。
5. 全コミット完了後、生成したコミットメッセージのみをコミットした順に出力する。
