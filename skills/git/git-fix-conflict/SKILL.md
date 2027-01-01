---
name: git-fix-conflict
description: Gitのコンフリクトを解消する。
allowed-tools: Read, Edit, Write, Bash(git:*), Bash(gh:*), Bash(cat:*), Bash(ls:*), Bash(bat:*), Bash(eza:*), Bash(grep:*), Bash(rg:*), Bash(head:*), Bash(tail:*), Bash(jq:*), Bash(test:*), Bash(make:*), Bash(npm:*), Bash(pnpm:*), Bash(yarn:*), Bash(go:*), Bash(cargo:*), Bash(uv:*)
---

# git-fix-conflict

進行中の操作があれば、そのコンフリクトを解消する。無ければ引数の番号で指定されたPR (省略時は現在のbranchのPR) とbaseのコンフリクトを解消してpushする。`github-pr-fix`から渡されたworktreeとpushコマンドがあれば使う。引数`--dry-run`があれば、何も変えずに、コンフリクトするファイルと解消方針の案だけを示す。

- 両側の設計が両立しないときは、該当するファイルと両側の違いを示して、どちらにするかをユーザーに聞く。
- merge commitの1行目は、`merge: resolve conflicts with <branch>`か`merge: <branch>とのコンフリクトを解消`にする。言語はPRか直近のcommitに合わせる。
- rebaseなどで履歴を書き換えたら、進行中だった操作を終えた場合も、push先と`git push --force-with-lease`を示して実行してよいか尋ねる。承認を得てから実行する。

解消し終えたら、依頼の言語に合わせて[日本語の報告書式](references/summary_template_ja.md)か[英語の報告書式](references/summary_template.md)を使う。ほかの言語なら見出しを訳す。
