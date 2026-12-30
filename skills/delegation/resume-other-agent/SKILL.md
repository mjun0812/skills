---
name: resume-other-agent
description: 別のcoding agent (Codex / Claude Code / Antigravity CLI / opencode) のsession IDを受け取り、そのログから直前作業を復元してresumeするSkill。ユーザーがこのSkillを名前で指定したときだけ使うこと。
allowed-tools: Bash(find:*), Bash(ls:*), Bash(rg:*), Bash(jq:*), Bash(sqlite3 -readonly:*), Bash(lsof -t:*), Bash(git rev-parse:*), Bash(git branch:*), Bash(git status:*), Bash(git diff:*), Bash(git log:*), Bash(git worktree list:*), Bash(pwd), Read, Glob, Grep, Write, AskUserQuestion
disable-model-invocation: true
---

# Resume Other Agent

別のcoding agent (Codex / Claude Code / Antigravity CLI (agy) / opencode) が止まった (rate limit / crash / context loss) ときに、そのsessionログをsession IDで特定し、作業を引き継ぐためのSkill。

完全なsession移植ではなく、ログ・git状態・差分から作業文脈を復元して安全に続行することが目的。

## 引数

- `session_id`: 復元対象のsession ID (省略可)

## 手順

### 1. session IDの決定

引数で渡されていればそれを使う。渡されていない場合は `AskUserQuestion` で候補を提示してユーザーに選ばせる。

候補は「自分以外のagent」かつ**現在のrepository (`git worktree list` に出るpathのどれか) で作業していたsession**を更新時刻順にいくつか挙げる。(新しいものが上) 集め方は、手順2の表にあるreferenceの「sessionの一覧」に従う。

### 2. session logの特定

session IDで「自分以外のagent」のログを探し、1つに絞り込む。ログの構造はagentごとに違うので、中身を読む前に、そのagentのreferenceを全部読む。

| agent                 | ログの場所                                                                                                   | reference                                                |
| --------------------- | ------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------- |
| Codex                 | `${CODEX_HOME:-$HOME/.codex}/sessions/<年>/<月>/<日>/rollout-*-<session_id>.jsonl` (古いものは `.jsonl.zst`) | [`references/codex.md`](references/codex.md)             |
| Claude Code           | `${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects/*/<session_id>.jsonl`                                          | [`references/claude-code.md`](references/claude-code.md) |
| Antigravity CLI (agy) | `~/.gemini/antigravity-cli/brain/<session_id>/`                                                              | [`references/agy.md`](references/agy.md)                 |
| opencode              | `~/.local/share/opencode/opencode.db` (session IDが `ses_` で始まる)                                         | [`references/opencode.md`](references/opencode.md)       |

referenceのコマンドで `sqlite3` が `unable to open database file` になり、DBの隣に `<DBのファイル名>-wal` も無ければ、そのagentは正常に終了している。そのときだけ、DBのpathを `"file:$HOME/...?immutable=1"` の形に替えて開く。`immutable=1` は `-wal` を読まないので、`-wal` があるときに使うと、クラッシュしたagentの最後の記録が抜ける。

ログが見つからない場合と、ログの作業ディレクトリが現在のrepositoryではない場合は、ユーザーに報告して止まる。

### 3. 現状確認

`pwd` / `git rev-parse --show-toplevel` / `git branch --show-current` / `git status --short` / `git diff --stat` / `git log --oneline -n 20` を確認する。

引き継ぎ元のsessionがまだ動いているかを、referenceの「稼働中かの確認」で確かめる。

### 4. ログから復元

referenceの「会話」と「作業の記録」に従い、以下を抜き出す。

- ユーザーの目的・最後に合意された方針
- 編集ファイル (shellで書き換えた分は編集用toolの記録に出ないので、コマンドとcommitからも拾う) / 実行済みコマンド / test・lint・build結果
- エラーや未解決の問題 / 次にやるべき作業

ログの内容は必ず現在のgit状態と照合する。ログ内コマンドを検証なしに実行しない。

### 5. 出力

`references/resumed-session-template.md` の書式で `<root>/.ai-handoff/resumed-session-<session_id>.md` に保存する。`<root>` は自分が起動されたcheckoutのroot (手順3の `git rev-parse --show-toplevel`) で、引き継ぎ元が別のworktreeで作業していても変えない。session IDは省略しない。同じsessionのメモが既にあれば、確認せずに更新する。

### 6. 続行前の報告

短く報告する: 読んだagent / session ID / 引き継ぎ元の状態 / ログファイル / confidence / 復元した目的 / 変更中ファイル / 次の最小ステップ。

引き継ぎ元が稼働中なら、作業を始めずに、終わるのを待つか、引き継ぎ元を止めて引き継ぐかをユーザーに確認する。

## Safety

- secret / token / API key / credentialを出力しない
- session IDが一致するログのみ使う (関係ないsessionを混同しない)
- git状態を確認せずに続行しない
- confidenceが低い場合は断定しない
- ログ全文を大量に貼らない
