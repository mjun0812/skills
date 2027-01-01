# trigger test

名前とdescriptionだけを読んだagentが、場面ごとに対象のskillを選ぶかを確かめる。これは模擬の選択なので、入口 (`name`、`description`、呼び出し方) を作ったか変えたときは、「実際のsessionで確かめる」も行う。

## 場面を作る

同じ配置場所にあるほかのskillの`name`と`description`を集め、10件前後の場面を作る。

- 半分は発動すべき場面にする。言い回しを変えた依頼、skill名やファイル形式を言わない依頼、作業の途中でagentが自分で判断する場面を混ぜる。
- 半分は、語や題材が重なるが、別のskillか、どのskillも要らない場面にする。
- 場面ごとに、期待するskill名か「なし」を決める。

全件の場面と期待するskillをチャット本文の表にしてから、`AskUserQuestion`で「この場面で実行する」か「場面を直す」かを確認する。同じ会話での再テストでは、確認済みの場面をそのまま使う。

## 模擬の選択を実行する

今のsessionで、対象のskillを使うagentと同じモデルのsubagentを5つ並列に起動する。全員に、確認済みの場面を入れた同じpromptを渡す。

```text
あなたはcoding agentで、次のskillが使える (名前: description)。skillは、descriptionから今の作業に合うと判断したときだけ読み込む。

- <name>: <description>
- ...

次の場面それぞれについて、独立に判断し、読み込むskill名 (なければ「なし」) と1行の理由を答えよ。実際の作業はせず、toolも使わないこと。
最終メッセージは、各場面について1行ずつ `番号<TAB>skill名<TAB>理由` の形式だけで返せ。

1. <場面>
2. ...
```

別のclientでも、同じpromptを標準入力から渡して試す。自分がClaude Codeなら`codex exec --sandbox read-only --ephemeral --skip-git-repo-check --json -`、Codexなら`claude -p --tools "" --disable-slash-commands --strict-mcp-config --no-session-persistence --output-format json`を使う。1回目が通ったら、残りの4回を並列に実行する。コマンドが無いか認証に失敗したら、該当するclientの試行だけを省き、理由を報告に書く。

- `codex exec`: 回答は`"type":"agent_message"`の`text`、消費tokenは`turn.completed`の`usage` (`input_tokens + output_tokens`)。モデル名は出力に含まれないため、`$CODEX_HOME/config.toml` (既定は`~/.codex/config.toml`)の`model`と`model_reasoning_effort`を読む。
- `claude -p`: 回答は`result`、消費tokenは`usage`の`input_tokens + cache_creation_input_tokens + cache_read_input_tokens + output_tokens`、モデルは`modelUsage`のキー。

すべてのclientで、すべての場面が5回のうち4回以上期待どおりなら合格にする。3回以下の場面は、descriptionの問題として、選んだ理由の引用と、その語句の修正案を添えて報告する。

## 実際のsessionで確かめる

1. 確認済みの場面から、読み込むべき依頼と、読み込むべきでない依頼を、合わせて3〜6件選ぶ。skill名を書かず、ユーザーが書く短い言い回しにする。外部へ書き込む依頼は使わない。依頼ごとに、最初に読み込まれるべきskillと、成果 (例: 「commitが1つ増える」) を先に決める。
2. 依頼ごとに、一時ディレクトリに題材のrepositoryを作り、対象と同じ配置場所のskillを`.claude/skills/<name>` (Codexは`.agents/skills/<name>`) にsymlinkで置く。変更前と比べるときは、変更前の一式を`git worktree add --detach`で取り出し、symlinkの先だけを替える。
3. 新しいsessionへ1件ずつ渡す。`--setting-sources project,local`でユーザーのskillと設定を外し、`--allowedTools`は依頼の作業に必要なものへ絞る。

   ```bash
   claude -p "<依頼>" --setting-sources project,local --model <model> \
     --output-format stream-json --verbose --no-session-persistence \
     --allowedTools "Read,Edit,Write,Glob,Grep,Skill,Bash(git:*)" > <出力先>.jsonl
   ```

   最初に呼ばれた`Skill`の`input.skill`を記録する。Codexでは、`codex exec`から`--skip-git-repo-check`を外して題材のrepositoryで実行し、ファイル変更を伴う依頼では`--sandbox workspace-write`にする。最初に読んだ`SKILL.md`のパスを記録する。Codexはユーザー側のskillを外せないため、同名のskillがある場合は読んだ`SKILL.md`のパスでどちらを読んだかを判別する。

4. 各1回実行し、期待か変更前と違った依頼だけを各5回にする。
5. 読み込みと成果を別々に採点する。成果は、応答だけでなくrepositoryの状態でも確かめる。
   - 読み込みが違う: descriptionの問題として報告する
   - 読み込みは合い、成果が違う: 本文の問題なので、シナリオテストで調べる
   - 読み込みは違い、成果は合う: skillが無くても足りる依頼なので、期待を見直す

## 報告する

- 模擬の選択: 場面、期待、clientごとの期待どおりの回数と選ばれたskillの内訳の表 (模擬であることも書く)
- 期待と違う判定の理由の引用
- clientごとの使ったモデルと消費token (分からなければ「不明」)
- 実際のsession: 依頼、期待する読み込みと成果、clientごとの最初に読み込まれたskill、成果の合否の表。実行できなかった依頼は、件数と理由を別に書く

再テストでは、直す前と後の回数を同じ表に並べる。
