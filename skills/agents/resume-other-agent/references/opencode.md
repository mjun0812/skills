# opencodeの履歴

opencode 2.7.0で確認した。

`~/.local/share/opencode/opencode.db` の `session_v2`、`session_message`、`session_part` を読む。`session`、`message`、`part` は旧形式のtableで、空である。

```bash
sqlite3 -readonly ~/.local/share/opencode/opencode.db "
  select title, directory, time_busy > coalesce(time_idle, -1) as running from session_v2 where id = '<session_id>'"
```

## 会話

```bash
sqlite3 -readonly ~/.local/share/opencode/opencode.db "
  select '[' || strftime('%Y-%m-%dT%H:%M:%SZ', m.time_created / 1000, 'unixepoch') || '] ' || m.type || ': '
    || coalesce(m.data ->> 'text', p.data ->> 'text', p.data -> 'state' -> 'content' -> 0 ->> 'text') as line
  from session_message m left join session_part p
    on p.message_id = m.id and (p.type = 'text' or p.data ->> 'name' = 'question')
  where m.session_id = '<session_id>' and m.type in ('user', 'assistant') and line <> ''
  order by m.seq, p.ordinal"
```

`question` への回答は、`assistant` の行に `User has answered your questions` で始まる文で出る。

## 作業の記録

`session_part` の `type` が `tool` の行にある。`data` の `name` がtoolの名前で、`shell` は `state.input.command`、`patch` は `state.input.patchText`。結果は `state.content` と `state.error` にある。

## 稼働中かの確認

上のqueryの `running` が `1` なら稼働中。

## sessionの一覧

```bash
sqlite3 -readonly ~/.local/share/opencode/opencode.db "
  select id, datetime(time_updated / 1000, 'unixepoch', 'localtime'), title from session_v2
  where parent_id is null and directory in ('<path>') order by time_updated desc limit 5"
```

## tableの構造が違うとき

`opencode session export <session_id> --standalone` でJSONに書き出す。`--standalone` を付けないと常駐のserviceが起動し、途中で止まっていたsessionを再開することがある。
