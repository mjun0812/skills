#!/usr/bin/env zsh
# boardに記録したagent、モデル、effortでworkerを起動する。
# slugが `-` なら、boardの先頭の `Persistent worker` に記録した設定で常駐workerを起動する (persistent.sh)。
set -euo pipefail

if (($# != 4)) || [[ ! -f $1/board.md ]]; then
    print -u2 "usage: ${0:t} <run-dir> <slug> <worker-name> <pane-id|block-id>"
    exit 2
fi
run_dir=$1 task=$2 worker=$3 pane=$4
source ${0:A:h}/tasks.sh

if [[ $task == - ]]; then
    record=("${(@s: / :)$(sed -n 's/^- Persistent worker: //p' $run_dir/board.md)}")
    agent=${record[3]:-} effort=${${record[4]:-}:#-}
else
    agent=${field[$task,Agent]:-} effort=${field[$task,Effort]:-}
fi
model=
[[ $agent == *:* ]] && model=${agent#*:}
agent=${agent%%:*}

typeset -a args
case $agent in
codex)
    [[ -n $model ]] && args+=(-m "$model")
    [[ -n $effort ]] && args+=(-c "model_reasoning_effort=$effort")
    args+=(--dangerously-bypass-approvals-and-sandbox)
    ;;
claude)
    [[ -n $model ]] && args+=(--model "$model")
    [[ -n $effort ]] && args+=(--effort "$effort")
    args+=(--dangerously-skip-permissions)
    ;;
opencode)
    args=(--auto --standalone)
    ;;
*)
    print -u2 -r -- "${0:t}: boardのtask $task に対応するagentが無い"
    exit 2
    ;;
esac

config=
if [[ $agent == opencode && -n $model ]]; then
    # 対話モードは --model を受け取らない。
    config=$(jq -cn --arg model "$model" '{model: $model}')
fi

if [[ $pane == block:* || -n $config ]]; then
    command_line="$agent ${(j: :)${(@q)args}}"
    [[ -n $config ]] && command_line="OPENCODE_CONFIG_CONTENT=${(q)config} $command_line"
fi
if [[ $pane == block:* ]]; then
    exec zsh ${0:A:h}/rex.sh start "$pane" "$command_line"
fi
if [[ -z $config ]]; then
    exec herdr agent start "$worker" --kind "$agent" --pane "$pane" --timeout 60000 -- "${args[@]}"
fi

# agent startは環境変数を渡せないため、モデル指定はOpenCodeのprocessの環境だけに渡す。
herdr pane run "$pane" "$command_line" >/dev/null
zmodload zsh/datetime
deadline=$((EPOCHSECONDS + 60))
while ((EPOCHSECONDS < deadline)); do
    if info=$(herdr agent get "$pane" 2>/dev/null); then
        state=$(jq -r '.result.agent | select(.agent == "opencode") | .agent_status' <<<$info)
        case $state in
        idle | done) exec herdr agent rename "$pane" "$worker" ;;
        blocked)
            herdr agent rename "$pane" "$worker" >/dev/null
            break
            ;;
        esac
    fi
    sleep 0.2
done
print -u2 -r -- "agent_not_ready: $pane"
exit 1
