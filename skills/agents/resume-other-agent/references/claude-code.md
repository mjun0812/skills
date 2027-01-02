# Claude Codeの履歴

Claude Code 2.1.358で確認した。

1行が1件のJSONで、`cwd` が作業ディレクトリ。1MBを超える行もあるので、行をそのまま出力しない。SubAgentの会話は、同じディレクトリの `<session_id>/subagents/agent-*.jsonl` にある。

## 会話

```bash
jq -Rr 'fromjson? | .timestamp as $t
  | if .type == "assistant" then ["assistant", .message.content]
    elif .type == "user" and .isMeta != true and (.origin.kind // "human") == "human" then ["user", .message.content]
    elif .type == "attachment" and .attachment.type == "queued_command" and .attachment.origin.kind == "human" then ["user", .attachment.prompt]
    else empty end
  | .[0] as $who | .[1]
  | if type == "string" then .
    else map(.text // (.content | strings | select(startswith("Your questions have been answered"))) // empty) | join("\n") end
  | select(. != "") | "[\($t)] \($who): \(.)"' <log>
```

- 応答の途中で送られたユーザーの発言は、`user` の行ではなく `attachment` の行にだけ残る
- `AskUserQuestion` への回答は、`user` の行の `tool_result` に残る
- `isCompactSummary` が `true` の `user` の行は、ユーザーの発言ではなく、圧縮した時点までの要約である

## 作業の記録

`assistant` の行の `tool_use` にある。`Bash` は `input.command`、`Edit` と `Write` は `input.file_path`。結果は、`tool_use_id` が同じ `tool_result` にある。

## 稼働中かの確認

```bash
jq -r 'select(.sessionId == "<session_id>") | "\(.status) pid=\(.pid)"' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/sessions/*.json
```

`busy` か `shell` なら稼働中。`shell` は、ターンが終わった後もbackgroundのコマンドが動いている状態で、コマンドが終わると自動で再開する。`idle` は入力待ちで、何も出なければ閉じている。

## sessionの一覧

作業ディレクトリのpathの英数字以外を `-` に置き換えた名前のディレクトリに、ログがまとまっている。

```bash
ls -t "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/projects/<置き換えた名前>/*.jsonl | head -5
```

題名は、ログの `type` が `ai-title` の行のうち、最後の行の `aiTitle` にある。
