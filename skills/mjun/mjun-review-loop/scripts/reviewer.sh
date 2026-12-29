#!/usr/bin/env zsh
# レビューするagentを隣のpaneで動かす。HerdrとRexの違いをここで吸収する。
# 起動時に権限確認を外すoptionは付けない。確認の画面が出たら、隣のpaneを見ているユーザーが答える。
# usage: reviewer.sh list
#        reviewer.sh start <kind>[:<model>] <作業dir>
#        reviewer.sh ask <pane> <依頼文のファイル>
#        reviewer.sh wait <pane> <結果のファイル>
#        reviewer.sh stop <pane>
#   list:  起動できるagentの種類 (<kind>) のうち、PATHにあるものを1行ずつ出力する
#   start: 自分のpaneの右に起動し、pane IDを出力する。入力を受け付ける状態にならなければ、IDを出力して終了コード1
#   ask:   依頼文を送る。agentが受け取ったことを確かめられなければ、終了コード1
#   wait:  結果のファイルが書かれ、agentの作業が終わるまで待つ。stdoutは次のどれか
#          done    = 書かれて、作業も終わった (agentは報告を書いた後に、レビュー用のworktreeを片付ける)
#          blocked = 確認の画面で止まった
#          stopped = agentが終了した
#          idle    = 書かれないまま、入力待ちが10分続いた (SubAgentを待つ間も入力待ちになるので、すぐには判定しない)
#   stop:  agentを終了し、paneを閉じる。start で作ったpaneだけに使う
# exit: 0 = 成功・done、1 = それ以外の結果、2 = 使い方の誤り、3 = HerdrとRexのどちらの中でもない
set -euo pipefail

me=${0:t}
usage() {
    print -u2 "usage: $me list | $me start <kind>[:<model>] <dir> | $me ask <pane> <request-file> | $me wait <pane> <result-file> | $me stop <pane>"
    exit 2
}
# Herdrの --kind と同じ名前。cursorとkiroは、同名のコマンドがエディタを開くので入れない
kinds=(codex claude opencode agy gemini copilot amp grok droid devin qwen kimi cline kilo pi omp mastracode hermes qodercli letta maki muse)
rex_agent=${0:A:h:h:h}/mjun-orchestrate/scripts/rex.sh

if [[ ${HERDR_ENV:-} == 1 ]]; then
    mux=herdr
elif [[ -n ${REX_BLOCK:-} ]]; then
    mux=rex
else
    print -u2 "$me: HerdrかRexの中で実行する"
    exit 3
fi

# idle | working | blocked | none
state_of() {
    local state
    if [[ $mux == rex ]]; then
        state=$(zsh $rex_agent state $1)
    else
        state=$(herdr agent get $1 2>/dev/null | jq -r '.result.agent.agent_status // "none"') || state=none
    fi
    case $state in
    done | error) print idle ;;
    unknown) print none ;;
    *) print -r -- ${state:-none} ;;
    esac
}

command=${1:-}
(($#)) && shift
case $command in
list)
    (($# == 0)) || usage
    for kind in $kinds; do
        whence -p $kind >/dev/null && print -r -- $kind
    done
    exit 0
    ;;
start)
    (($# == 2)) && [[ -d $2 ]] || usage
    kind=${1%%:*} model= dir=${2:A}
    [[ $1 == *:* ]] && model=${1#*:}
    ((${kinds[(Ie)$kind]})) || usage
    args=()
    [[ -n $model ]] && args=(--model $model)
    if [[ $mux == rex ]]; then
        pane=$(rex split -s $REX_BLOCK -b $REX_BLOCK --split=right --focus=false --label reviewer -c $dir --json | jq -er '.block_ids[0]')
        # rex.shは空のIDを自分のpaneとして扱うので、送る前に確かめる
        [[ $pane == block:* && $pane != $REX_BLOCK ]]
        print -r -- $pane
        zsh $rex_agent start $pane "$kind ${(j: :)${(@q)args}}" >/dev/null
    else
        pane=$(herdr pane split --current --direction right --cwd $dir --no-focus | jq -er '.result.pane.pane_id')
        print -r -- $pane
        herdr agent start reviewer-${pane//[^a-z0-9]/-} --kind $kind --pane $pane --timeout 60000 -- $args >/dev/null
    fi
    ;;
ask)
    (($# == 2)) && [[ -n $1 && -s $2 ]] || usage
    if [[ $mux == rex ]]; then
        # agyはサインイン中も入力待ちと報告し、その間に送った依頼は消えるので、受け取らなければ1回だけ送り直す
        [[ $(zsh $rex_agent prompt $1 "$(<$2)") == received ]] ||
            [[ $(zsh $rex_agent prompt $1 "$(<$2)") == received ]]
    else
        herdr agent prompt $1 "$(<$2)" >/dev/null
    fi
    ;;
wait)
    (($# == 2)) && [[ -n $1 ]] || usage
    idle_since=
    while true; do
        state=$(state_of $1)
        [[ -s $2 && $state == (idle|none) ]] && print done && exit 0
        case $state in
        blocked) print blocked && exit 1 ;;
        none) print stopped && exit 1 ;;
        idle)
            : ${idle_since:=$SECONDS}
            ((SECONDS - idle_since >= 600)) && print idle && exit 1
            ;;
        *) idle_since= ;;
        esac
        sleep 3
    done
    ;;
stop)
    (($# == 1)) && [[ -n $1 ]] || usage
    if [[ $mux == rex ]]; then
        [[ $1 == block:* && $1 != $REX_BLOCK ]] || usage
        if [[ $(state_of $1) != none ]]; then
            zsh $rex_agent prompt $1 /exit >/dev/null || true
            zsh $rex_agent wait $1 --until none --timeout 10000 >/dev/null || true
        fi
        rex block close -s $1 $1 >/dev/null
    else
        [[ $1 != ${HERDR_PANE_ID:-} ]] || usage
        if [[ $(state_of $1) != none ]]; then
            herdr agent prompt $1 /exit >/dev/null || true
            for _ in {1..10}; do
                [[ $(state_of $1) == none ]] && break
                sleep 1
            done
        fi
        herdr pane close $1 >/dev/null
    fi
    ;;
*) usage ;;
esac
