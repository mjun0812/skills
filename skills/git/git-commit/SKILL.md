---
name: git-commit
description: 現在の変更を確認して、コミットするSkill。git commitを実行する際に使用する。
allowed-tools: Bash(git status:*), Bash(git add:*), Bash(git branch:*), Bash(git diff:*), Bash(git commit:*)
---

# git commit

`git diff --cached`、`git diff`、`git status`、`git branch --show-current`で対象を確認する。

- 変更なしならその旨を報告して終了する。
- stage済みの変更があれば、その分だけを1つのcommitにする。`git add`は行わない。
- stage済みの変更がなければ、目的ごとに実装・テスト・文書をまとめる。同じファイルを含む単位や共通の変更に依存する単位は統合する。単位ごとに`git add <ファイル>`してcommitする。

[Conventional Commits](references/conventional_commits.md)に従い、scopeなしの`<type>: <description>`、空行、1行1変更の箇条書きの順で書く。機能追加は`feat`、バグ修正は`fix`。破壊的変更やfooterの規則はリンク先で確認する。

引数`language`の言語で書く。既定は英語。英語の箇条書きは命令形(`- Add retry on login failure`)、日本語は体言止め(`- ログイン失敗時のリトライ処理を追加`)とし、ですます調は使わない。

`git commit -m "<メッセージ>"`で実行し、pushしない。

## 完了時の出力

最終回答は生成したcommitメッセージだけにする。1件につき次のブロックを1つ、commit順に返す。前後に完了報告、branch名、SHA、stageやpushの状況を付け足さない。

```text
<type>: <description>

- <変更内容>
```
