#!/usr/bin/env zsh
# 止まったworkerが何を待っているかを、paneの画面を読まずに出力する。
# 画面はpaneの大きさで折り返され、長い質問は上へ流れて消える。会話履歴には、発言と質問が大きさに左右されずに残る。
# 出力するのは次の3つで、読めたものだけを出す。
#   reported:        Rexで、agentが状態と一緒に端末へ報告した文
#   last message:    workerの最後の発言
#   tool call:       その発言の後に呼んだtool (新しいものから3つまで) の名前と引数。結果が返ったか (returned / no result yet) を添える。
#                    質問の画面で止まったworkerでは、質問文と選択肢がここに入る
# 会話履歴を読めるのはclaudeとcodexである。依頼の本文にある報告ファイルのパスの文で、workerの履歴を見分ける。
# usage: last.sh <run-dir> <slug>
# exit: 0 = 何か出力した、1 = 読めるものが無い、2 = 使い方の誤り、その他 = rexかjqの失敗
set -euo pipefail

me=${0:t}
(($# == 2)) && [[ -f $1/board.md ]] || {
    print -u2 "usage: $me <run-dir> <slug>"
    exit 2
}
run_dir=${1:A} slug=$2
out=()

pane=$(awk -v heading="## $slug" '
    $0 == heading { found = 1; next }
    /^## / { found = 0 }
    found && /^- Worker: / { for (i = 1; i < NF; i++) if ($i == "pane") print $(i + 1) }
' $run_dir/board.md)
if [[ $pane == block:* ]]; then
    reported=$(zsh ${0:A:h}/rex.sh msg $pane)
    [[ -n $reported ]] && out+=('--- reported' "$reported")
fi

# 履歴は全sessionの分が溜まっているので、2日以内に書き換えられたものだけを探す
codex_home=${CODEX_HOME:-$HOME/.codex}
recent=(${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects/*/*.jsonl(N.m-2) $codex_home/sessions/*/*/*/*.jsonl(N.m-2))
found=()
(($#recent)) && found=(${(f)"$(grep -l -F -- "Write your report to $run_dir/reports/$slug.md when you finish" $recent || true)"})
if (($#found)); then
    # workerを起動し直すと同じ依頼の履歴が増えるので、最後に書き換えられたものを読む
    found=(${(f)"$(ls -t $found)"})
    file=$found[1]
    codex=false
    [[ $file == $codex_home/* ]] && codex=true
    # 書き込みの途中の行はJSONとして読めないので飛ばす
    said=$(jq -rRn --argjson codex $codex '
        def entries:
            if $codex then
                select(.type == "response_item") | .payload
                | if .type == "message" and .role == "assistant" then {text: ([.content[]?.text // empty] | join(""))}
                  elif .type == "function_call" or .type == "custom_tool_call" then {call: .name, id: .call_id, input: (.arguments // .input // "" | tostring)}
                  elif .type == "function_call_output" or .type == "custom_tool_call_output" then {returned: .call_id}
                  else empty end
            elif .isSidechain == true then empty
            elif .type == "assistant" then
                .message.content[]?
                | if .type == "text" then {text} elif .type == "tool_use" then {call: .name, id, input: (.input | tojson)} else empty end
            elif .type == "user" then .message.content[]? | select(.type == "tool_result") | {returned: .tool_use_id}
            else empty end;
        [inputs | fromjson? | entries | select(.text != "")] as $all
        | [$all[] | .returned // empty] as $returned
        | [$all[] | select(has("returned") | not)] as $items
        | ($items | map(has("text")) | rindex(true)) as $last
        | (if $last != null then "--- last message", $items[$last].text[-3000:] else empty end),
          ($items[(($last // -1) + 1):]
            # codexは回答を待つ間、同じ引数のwaitを呼び続ける。同じ呼び出しは最後の1つにまとめ、質問の呼び出しが押し出されないようにする
            | reduce .[] as $c ([]; map(select(.call != $c.call or .input != $c.input)) + [$c])
            | .[-3:][]
            | "--- tool call, \(if .id as $id | any($returned[]; . == $id) then "returned" else "no result yet" end): \(.call)", .input[:1500])
    ' $file)
    [[ -n $said ]] && out+=("$said")
fi

(($#out)) || exit 1
print -rl -- $out
