# Codexの履歴

codex-cli 0.180.0で確認した。

1行が1件のJSONで、1行目の `payload.cwd` が作業ディレクトリ。古いログは `.jsonl.zst` に圧縮されているが、`rg -z` ならどちらも同じ書き方で読める。

## 会話

`payload.type` が `item_completed` の行の `payload.item` に、ユーザーの発言 (`UserMessage`) とCodexの発言 (`AgentMessage`) がある。

```bash
rg -z '"item_completed"' <log> | jq -Rr 'fromjson?
  | select(.payload.type == "item_completed") | .timestamp as $t | .payload.item
  | select(.type == "UserMessage" or .type == "AgentMessage")
  | "[\($t)] \(.type): \([.content[].text?] | join(""))"'
```

- `jq -R` と `fromjson?` は、壊れた行で止まらずに残りを読むために付ける
- `response_item` の行は会話として読まない。`role` が `user` の `message` には注入された文が混ざり、`agent_message` はSubAgentからの連絡である
- 質問toolへの回答は `UserMessage` にならず、toolの出力に残る。`rg -zo '\{\\"answers\\":\{.*?\]\}\}\}' <log>` で取り出す
- 0.145以前のログには、発言の `item_completed` が無い。`event_msg` の行のうち、`payload.type` が `user_message` と `agent_message` のものの `payload.message` を読む

## 作業の記録

会話と同じ `item_completed` の行にある。

| `payload.item.type` | 内容                                        |
| ------------------- | ------------------------------------------- |
| `CommandExecution`  | `command`、`exit_code`、`aggregated_output` |
| `FileChange`        | `changes` のkeyが、編集したファイルのpath   |

## 稼働中かの確認

```bash
rg -z '"type":"(task_started|task_complete|turn_aborted)"' <log> | tail -1 | jq -r '"\(.timestamp) \(.payload.type)"'
lsof -t <log>
```

最後が `task_started` で、`lsof` がPIDを返せば稼働中。PIDを返さなければ、ターンの途中で止まっている。長いコマンドの実行中はログが増えないので、ログの更新時刻では判断しない。

## sessionの一覧

```bash
sqlite3 -readonly "${CODEX_HOME:-$HOME/.codex}/state_5.sqlite" "
  select id, datetime(updated_at, 'unixepoch', 'localtime'), substr(replace(title, char(10), ' '), 1, 80) from threads
  where thread_source = 'user' and cwd in ('<path>') order by updated_at desc limit 5"
```
