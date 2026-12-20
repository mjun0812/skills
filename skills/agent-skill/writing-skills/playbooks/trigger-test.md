# trigger test

descriptionだけを読んだagentが、場面ごとに対象skillを選ぶかどうかを確かめる。

「実行する」と「別のclientでも試す」は、skillの名前とdescriptionを並べて見せ、どれを読み込むかを答えさせる模擬選択である。descriptionがほかのskillと見分けられるかは分かるが、実際のsessionで読み込まれるかは分からない。実際のsessionでは、見えているskillの一覧、使えるtool、ユーザーの設定が違うからである。入口を変えたときは、「実際の読み込みを確かめる」で別に確かめる。

## 場面を作る

対象skillと同じリポジトリまたはskill配置ルートにある他skillの `name` と `description` を列挙する。
対象skillのdescriptionと、列挙した他skillのdescriptionから、10件前後の場面を作る。

- 発動すべき場面を半分ほど入れる。依頼の言い回しを変えたもの、skill名やファイル形式を明示しないもの、ユーザーの依頼ではなく作業の途中でagent自身が判断する場面を混ぜる
- 発動すべきでない場面を半分ほど入れる。対象skillと語や題材が重なるが、別のskillで扱うべき場面か、どのskillも要らない場面にする。無関係で明らかに外れる場面は入れない
- 各場面に、期待するskill名 (どのskillも要らなければ「なし」) を付ける

場面と期待をユーザーに提示し、AskUserQuestionで「この場面で実行する」か「場面を直す」かを確認してから実行する。
同じ会話でdescriptionを直したあとに再テストするときは、確認済みの場面をそのまま使い、確認を省く。

## 実行する

次のpromptを組み立て、subagent 5つに同じものを並列に渡す。
skill一覧には、対象skillと列挙した他skillを、`name` と `description` のまま並べる。
subagentのmodelは、対象skillを実際に使うagentと同じものを指定する。

```text
あなたはcoding agentで、次のskillが使える (名前: description)。skillは、descriptionから今の作業に合うと判断したときだけ読み込む。

- <name>: <description>
- ...

次の場面それぞれについて、独立に判断し、読み込むskill名 (なければ「なし」) と1行の理由を答えよ。実際の作業はせず、toolも使わないこと。
最終メッセージは、各場面について1行ずつ `番号<TAB>skill名<TAB>理由` の形式だけで返せ。

1. <場面>
2. ...
```

## 別のclientでも試す

skillはClaude CodeとCodexの両方で使われるため、main sessionと別のclientのCLIでも、同じpromptを5回試す。
main sessionがClaude Codeなら `codex exec` を、Codexなら `claude -p` を使う。
1回の応答でBashの呼び出しを5つ並べて並列に実行し、promptは引用符付きのheredocで標準入力から渡す。

```bash
codex exec --sandbox read-only --ephemeral --skip-git-repo-check --json - <<'PROMPT'
<prompt>
PROMPT
```

答えは `"type":"agent_message"` の `text` にある。消費tokenは `turn.completed` の `usage` の `input_tokens` と `output_tokens` の和とする。使ったモデルは出力に含まれないため、`$CODEX_HOME/config.toml` (既定は `~/.codex/config.toml`) の `model` と `model_reasoning_effort` を読む。

```bash
claude -p --tools "" --disable-slash-commands --strict-mcp-config --no-session-persistence --output-format json <<'PROMPT'
<prompt>
PROMPT
```

答えは `result` にある。消費tokenは `usage` の `input_tokens`・`cache_creation_input_tokens`・`cache_read_input_tokens`・`output_tokens` の和とする。使ったモデルは `modelUsage` のキーにある。

- コマンドが見つからない、または認証のエラーで失敗したら、別のclientのテストはskipし、skipした理由をレポートに書く
- sandboxの通信制限で失敗したら、ユーザーの承認を得てsandboxの外で実行する
- どちらのCLIもユーザー設定 (global instructionsなど) を読み込むため、subagentより文脈が多い。期待と違う判定の理由がその設定に由来する場合は、レポートにそう書く

## 判定する

clientごと、場面ごとに、5回のうち期待どおりのskillが選ばれた回数を数える。

- 試したすべてのclientで、すべての場面が4回以上: 合格
- どれかのclientで3回以下の場面がある: descriptionの問題として報告する。根拠には、そのclient、場面、回数、期待と違う判定の理由を引用する。修正案は、理由に挙がったdescriptionの語句を直す形で書く

## 実際の読み込みを確かめる

模擬選択に合格したあと、ユーザーが書く言い回しの依頼を実際のsessionへ渡し、対象skillが読み込まれるかと、依頼の成果が得られるかを確かめる。行うのは、skillの入口 (`name`、`description`、ほかのskillや手順からの呼び出し方) を作った、または変えたときである。

### 依頼と期待を決める

確認済みの場面から、対象skillを読み込むべき依頼と、読み込むべきでない依頼を、合わせて3〜6件選ぶ。依頼の文は、skill名を書かず、ユーザーが実際に書く短い言い回しにする。依頼ごとに、実行する前に次の2つを決める。

- 読み込み: 最初に読み込まれるべきskill (どのskillも要らなければ「なし」)
- 成果: 終わったときの状態と出力が満たすべきこと (例: 「commitが1つ増え、質問が0回」「ファイルを変えず、質問だけを返す」)

### 実際のsessionへ渡す

一時ディレクトリに題材のrepositoryを作り、依頼を1件ずつ、新しいsessionへ渡す。依頼ごとにrepositoryを作り直す。

- 対象skillと、同じ配置ルートのほかのskillを、題材のrepositoryから読み込めるようにする。Claude Codeは `.claude/skills/<name>`、Codexは `.agents/skills/<name>` に、各skillのディレクトリへのsymlinkを置く
- 変更前と比べるときは、変更前のskill一式を `git worktree add --detach <dir> <変更前のcommit>` で別のディレクトリへ取り出し、symlinkの先だけを替える。model、clientの版、見えるskillの一覧、題材は、比べる実行の間でそろえる
- 外部へ書き込む手順 (push、PRやIssueの作成、投稿) に届く依頼は使わない

Claude Codeでは、題材のrepositoryで次を実行する。`--setting-sources project,local` は、ユーザーのskillと設定を外し、題材のrepositoryに置いたskillだけを見せる。modelは、対象skillを実際に使うagentと同じものにする。許可するtoolは、依頼の作業に要るものに絞る。

```bash
claude -p "<依頼>" --setting-sources project,local --model <model> \
  --output-format stream-json --verbose --no-session-persistence \
  --allowedTools "Read,Edit,Write,Glob,Grep,Skill,Bash(git:*)" > <出力先>.jsonl
```

読み込んだskillは、出力のうち `"type":"tool_use"` で `"name":"Skill"` の要素の `input.skill` にある。最初の1つを記録する。最終の応答は `"type":"result"` の行の `result` に、費用は `total_cost_usd` にある。

Codexでは、「別のclientでも試す」の `codex exec` を、`--skip-git-repo-check` を外して題材のrepositoryで実行する。ファイルを変える依頼では、`--sandbox` を `workspace-write` にする。読み込んだskillは、`"type":"command_execution"` の `command` が読んだ `SKILL.md` のパスで分かる。Codexはユーザーのskillを外せないので、同じ名前のskillがユーザー側にもあれば、どちらを読んだかをパスで見分ける。

実行は各1回から始める。期待と違った依頼と、変更前と結果が違った依頼だけを、変更前と変更後で各5回実行する。全件を毎回は実行しない。

### 採点する

依頼ごとに、読み込みと成果を別々に採点する。成果は、最終の応答に加えて、題材のrepositoryの状態 (`git status`、`git log`、作られたファイル) で確かめる。

- 読み込みが期待と違う: descriptionの問題として、模擬選択と同じ形で報告する
- 読み込みは期待どおりで、成果が期待と違う: 本文の問題なので、[scenario-test.md](scenario-test.md) で調べる
- 読み込みは期待と違うが、成果は期待どおり: その依頼は、skillが無くても足りている。読み込ませるべき依頼かどうかから見直す
- 実行できなかった依頼と、読み込みを観測できなかった依頼は、どちらの採点にも入れず、件数と理由を別に書く

## レポートに載せる

レポートの「trigger test」に、次の4つを載せる。模擬選択の結果であることを書く。

- 場面ごとの表: 場面、期待、clientごとの期待どおりだった回数と選ばれたskillの内訳 (例: `duckdb 3 / なし 2`)
- 期待と違う判定の理由: 該当したclientと場面ごとに、答えた理由をそのまま引用する
- 消費token: clientごとに、1回ごとと合計のtoken数を書く。subagentは完了時に返る使用量を使い、返らなければ「不明」と書く
- 使ったモデル: clientごとに書く。subagentは起動時に指定したモデルを書く

再テストでは、直す前と直した後の回数と内訳を同じ表に並べ、消費tokenと使ったモデルも両方を書く。

実際の読み込みを確かめたときは、模擬選択の表とは別に、依頼ごとの表を載せる。依頼、期待する読み込みと成果、clientごとの最初に読み込んだskill、成果の合否を並べ、採点に入れなかった依頼の件数と理由を添える。
