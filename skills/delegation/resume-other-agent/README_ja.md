# resume-other-agent

[English](README.md)

別のcoding agent(Codex、Claude Code、Antigravity CLI、opencode)のsession IDを受け取り、そのsessionログを特定する。ログと現在のgit状態から直前の作業を復元し、安全に続行するための引き継ぎメモを書く。agentが止まった(rate limit / crash / context loss)ときのためのskillで、sessionを丸ごと移植するものではない。

出力は、agentを起動したcheckoutの直下の`.ai-handoff/resumed-session-<session_id>.md`で、`references/resumed-session-template.md`の書式で書く。引き継ぎ元が別のworktreeで作業していても、保存先は変わらない。ファイル名にsession IDが入るので、別のsessionの引き継ぎメモを上書きしない。

`disable-model-invocation: true`のskillである。ユーザーが名前で指定したときだけ実行し、実行中のagentが依頼文から自発的に選ぶことはない。

## 使い方

```text
/resume-other-agent
/resume-other-agent <session_id>
```

Codexでは`$resume-other-agent`で指定する。

## 引数

| 引数         | 効果                                                                         |
| ------------ | ---------------------------------------------------------------------------- |
| `session_id` | 復元対象のsession。省略した場合は、現在のrepositoryの候補sessionを提示する。 |

## 動作

- session IDを決める。渡されていなければ`AskUserQuestion`で候補を提示する。候補は、自分以外のagentのsessionのうち、現在のrepository(worktreeを含む)で作業していたものを新しい順に挙げる。
- session IDでログを特定し、そのagentのreferenceに従って読む。referenceには、履歴の構造、会話の取り出し方、稼働中かの確認、sessionの一覧の出し方がある([Codex](references/codex.md)、[Claude Code](references/claude-code.md)、[Antigravity CLI](references/agy.md)、[opencode](references/opencode.md))。該当するログがない場合と、別のrepositoryのsessionだった場合は、ユーザーに報告して止まる。
- `pwd`、`git rev-parse --show-toplevel`、`git branch --show-current`、`git status --short`、`git diff --stat`、`git log --oneline -n 20`で現状を確認する。引き継ぎ元のsessionがまだ動いているかも確かめる。稼働中なら、作業を始めずに、終わるのを待つか、引き継ぎ元を止めて引き継ぐかをユーザーに確認する。
- ログからユーザーの目的と最後に合意された方針、編集ファイル、実行済みコマンド、test・lint・build結果、エラーや未解決の問題、次にやるべき作業を抜き出す。すべて現在のgit状態で確かめる。
- 結果を`.ai-handoff/resumed-session-<session_id>.md`に保存する。同じsessionのメモが既にあれば、確認せずに更新する。
- 続行前に、復元した目的と次の一歩を短く伝える。最後の応答は、引き継ぎ元のagentとsession ID、その状態、ログファイル、目的、変更中だったファイル、復元の確からしさから始める。

安全規則:

- secret、token、API key、credentialを出力しない。
- session IDが一致するログだけを使い、関係ないsessionと混同しない。
- ログ内のコマンドを検証なしに再実行しない。
- git状態を確認せずに続行しない。
- confidenceが低い場合は言い切らず、ログ全文を大量に貼らない。

## 依存

- `git`、`rg`、`jq`
- 任意: `sqlite3`(Antigravity CLIとopencodeの履歴、Codexのsession一覧)、`lsof`(Codexの稼働確認)、`zstd`(Codexの圧縮されたログ)

手順の詳細は[SKILL.md](SKILL.md)を参照。
