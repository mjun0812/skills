---
name: resume-other-agent
description: 別のcoding agent (Codex、Claude Codeなど) のsessionのログから作業を復元し、続きを行う。名前で指定されたときだけ使う。
allowed-tools: Bash(find:*), Bash(ls:*), Bash(rg:*), Bash(jq:*), Bash(sqlite3 -readonly:*), Bash(lsof -t:*), Bash(git rev-parse:*), Bash(git branch:*), Bash(git status:*), Bash(git diff:*), Bash(git log:*), Bash(git worktree list:*), Bash(pwd), Read, Glob, Grep, Write, AskUserQuestion
disable-model-invocation: true
---

# Resume Other Agent

止まった別のcoding agentのsessionを、ログとgitの状態から復元し、作業を続ける。

## 1. sessionを決める

引数にsession IDがあれば、それを使う。無ければ、実行中のagentと同じ種類を候補から外す(Codexで実行中ならほかのCodexのsessionも除く)。残りのagentについて次の表のreferenceの「sessionの一覧」を使い、`git worktree list`に出る全checkoutのsessionを集める。agentごとの一覧を合わせて更新日時を同じタイムゾーンで比較し、新しい順に並べてから`AskUserQuestion`で選んでもらう。

| agent                 | ログの場所                                                                                                   | reference                                              |
| --------------------- | ------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------ |
| Codex                 | `${CODEX_HOME:-$HOME/.codex}/sessions/<年>/<月>/<日>/rollout-*-<session_id>.jsonl` (古いものは `.jsonl.zst`) | [references/codex.md](references/codex.md)             |
| Claude Code           | `${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects/*/<session_id>.jsonl`                                          | [references/claude-code.md](references/claude-code.md) |
| Antigravity CLI (agy) | `~/.gemini/antigravity-cli/brain/<session_id>/`                                                              | [references/agy.md](references/agy.md)                 |
| opencode              | `~/.local/share/opencode/opencode.db` (session IDが `ses_` で始まる)                                         | [references/opencode.md](references/opencode.md)       |

指定されたIDのログが無いとき (似たIDがあっても別のsessionとみなす) と、ログの作業ディレクトリが現在のrepositoryでないときは、ユーザーに報告して止まる。

## 2. 復元する

ログを読む前に、そのagentのreferenceを全部読む。会話は「会話」のコマンドをそのまま実行して読む。自分で書いた抽出では、応答の途中で送られた発言や質問への回答が抜ける。

- 「稼働中かの確認」で、引き継ぎ元がまだ動いているかを確かめる。
- ユーザーの目的、最後に合意した方針、編集したファイル、実行したコマンドとテストの結果、未解決の問題、次の作業を抜き出す。shellで書き換えたファイルは編集用のtoolの記録に出ないので、コマンドとcommitからも拾う。
- ログの内容を、`pwd`・`git rev-parse --show-toplevel`・`git branch --show-current`・`git status --short`・`git diff --stat`・`git log --oneline -n 20`で確かめた現在のgit状態と差分に照らし合わせる。ログにあるコマンドを、確かめずに実行しない。

`sqlite3`が`unable to open database file`になり、DBの隣に`<DBのファイル名>-wal`が無いときだけ、pathを`"file:$HOME/...?immutable=1"`の形に替えて開く。`-wal`があるときに使うと、最後の記録が抜ける。

[references/resumed-session-template.md](references/resumed-session-template.md)を読み、見出しの文言と順序を保って各欄を埋める。分からない欄は「不明」と書き、`<root>/.ai-handoff/resumed-session-<session_id>.md`に保存する(`session ID`は省略しない)。引き継ぎ元が別のworktreeでも、`<root>`には自分が起動されたcheckoutのrootを使う。同じsessionのメモがあれば、確認せずに更新する。メモと発話にsecretやtokenを含めず、ログ全文を大量に貼らない。

## 3. 報告して続ける

引き継ぎ元が稼働中なら、作業を始めずに、終わるのを待つか、止めて引き継ぐかをユーザーに確認する。稼働していなければ、メモを保存した後にrepositoryのファイルを変える前で、復元した目的と次の一歩を1〜2文で伝えてから続きを進める。

最後の応答は、次の欄から始める。途中の発話は要約されて届くことがあり、メモはユーザーの目に入らない。

```text
引き継ぎ元: <agent> <session ID> (<稼働中 | 停止中と、止まった理由>)
ログ: <読んだファイルのpath>
目的: <復元した目的>
変更中だったファイル: <path>
確からしさ: <高 | 中 | 低> (<理由>)
```
