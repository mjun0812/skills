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

解消し終えたら、依頼の言語で、次の形で始まる応答を返す。

```markdown
| ファイル | 解決方法 | 理由 |
| -------- | -------- | ---- |

- 操作の種類:
- 作ったcommitの数:
- push:
```
