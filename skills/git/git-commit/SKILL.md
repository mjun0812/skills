---
name: git-commit
description: 変更をgit commitする。
allowed-tools: Bash(git status:*), Bash(git add:*), Bash(git branch:*), Bash(git diff:*), Bash(git commit:*)
---

# git commit

変更を現在のbranchにcommitする。pushはしない。

stagedの変更があれば、それだけを1コミットにする。無ければ目的ごとに分け、実装と、そのテストや説明文書は同じ単位に入れる。同じファイルや共通の変更に依存する目的も1コミットにまとめる。

メッセージの言語は引数`language` (`ja`、`en`)またはユーザーの指定に従う。指定が無ければ会話の言語にかかわらず英語で書く。

```text
<type>: <description>

- <変更1つにつき1行>
```

typeはConventional Commitsに従い、scopeは付けない。破壊的変更は`<type>!:`にする。本文は必ず付け、日本語は体言止め、英語は命令形にする。

最後に、コミットメッセージだけをcommitした順に出力する。
