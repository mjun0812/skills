# Antigravity CLI (agy) の履歴

agy 1.6.6で確認した。

`~/.gemini/antigravity-cli/brain/<session_id>/.system_generated/logs/transcript_full.jsonl` を読む。隣の `transcript.jsonl` は長い内容が切り詰められている。`conversations/<session_id>.db` は中身がprotobufで、同じ内容がtranscriptにあるので解読しない。

作業ディレクトリはtranscriptに無く、`conversation_summaries.db` にある。

```bash
sqlite3 -readonly ~/.gemini/antigravity-cli/conversation_summaries.db "
  select workspace_uris, status from conversation_summaries where conversation_id = '<session_id>'"
```

## 会話

```bash
jq -Rr 'fromjson? | .created_at as $t
  | (if .type == "USER_INPUT" then "user"
     elif .type == "PLANNER_RESPONSE" then "assistant"
     elif .type == "GENERIC" and (.content // "" | test("\nA1: ")) then "answer"
     else empty end) as $who
  | .content // "" | select(. != "") | "[\($t)] \($who): \(.)"' <transcript_full.jsonl>
```

- `USER_INPUT` は、`<USER_REQUEST>` の中がユーザーの発言である
- `ask_question` への回答は `USER_INPUT` にならず、`GENERIC` の行に `A1: …` の形で残る

## 作業の記録

| 行                                 | 内容                                                                                  |
| ---------------------------------- | ------------------------------------------------------------------------------------- |
| `PLANNER_RESPONSE` の `tool_calls` | `run_command` は `args.CommandLine`、`edit_file` と `write_file` は `args.Path`       |
| `GENERIC`                          | toolの結果。長い出力の全文は `.system_generated/steps/<step_index>/output.txt` にある |
| `SYSTEM_MESSAGE`                   | 通知。利用枠の上限 (`RESOURCE_EXHAUSTED`) で止まったこともここに残る                  |

## 稼働中かの確認

上のqueryの `status` が `CASCADE_RUN_STATUS_RUNNING` なら稼働中。ほかの値や空なら、稼働中ではない。

## sessionの一覧

```bash
sqlite3 -readonly ~/.gemini/antigravity-cli/conversation_summaries.db "
  select conversation_id, last_modified_time, title from conversation_summaries
  where parent_conversation_id = '' and workspace_uris like '%\"file://<path>\"%' order by last_modified_time desc limit 5"
```
