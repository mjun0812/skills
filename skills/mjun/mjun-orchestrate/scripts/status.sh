#!/usr/bin/env zsh
# board、multiplexer (HerdrかRex) が返すagentの状態、workerの報告ファイルを合わせて、taskの状態を出力する。
# boardのStatusはorchestratorが最後に確かめた値なので、runningのtaskはmultiplexerの今の状態で表示する。
# ユーザーへ伝え終えた完了task (Status: done かつ Told: yes) は件数だけを出す。
# usage: status.sh [--json] <run-dir>
#        status.sh [--json] --pane <pane-id>
# 既定ではMarkdownの表を出す。--json は、orchestratorの画面にworkerの状態を並べるprogramが読む形で出す。
# --pane は、今のrepositoryにあるrun dirのうち、そのpaneのorchestratorが最後に書き換えたものを対象にする。
# modeを終えたrun dir (boardに `Ended` がある) は対象にしない。該当するrun dirが無ければ、taskが無いものとして出力する。
# exit: 0 = 出力した、2 = 使い方の誤り、その他 = herdr・rex・jqの失敗
set -euo pipefail
zmodload zsh/datetime
zmodload -F zsh/stat b:zstat

me=${0:t}
usage() {
    print -u2 "usage: $me [--json] <run-dir> | $me [--json] --pane <pane-id>"
    exit 2
}
zparseopts -D -E -F -- -json=json -pane:=pane 2>/dev/null || usage

run_dir=
if (($#pane)); then
    (($# == 0)) || usage
    root=$(git rev-parse --show-toplevel 2>/dev/null) || root=
    for board in $root/.mjun/orchestrate/*/board.md(Nom); do
        [[ $(grep -m1 '^- Orchestrator: ' $board) == *"pane $pane[2]"[,\)]* ]] || continue
        # 最後に書き換えたboardがmodeを終えていれば、そのpaneにorchestratorはいない
        grep -q '^- Ended: ' $board || run_dir=${board:h}
        break
    done
    if [[ -z $run_dir ]]; then
        (($#json)) && print '{"tasks":[]}'
        exit 0
    fi
else
    (($# == 1)) && [[ -f $1/board.md ]] || usage
    run_dir=$1
fi

# 依頼文は字下げしてあるので、行頭の `## ` と `- ` はboardの見出しとフィールドだけに一致する。
# フィールド名の空白は `_` に置き換えて連想配列のキーにする
typeset -a slugs
typeset -A field
slug=
while IFS= read -r line; do
    if [[ $line == '## '* ]]; then
        slug=${line#\#\# }
        slugs+=$slug
    elif [[ -n $slug && $line =~ '^- ([A-Za-z ]+): (.*)$' ]]; then
        field[$slug,${match[1]// /_}]=$match[2]
    fi
done <$run_dir/board.md

typeset -A pane_state pane_model
if [[ $(grep -m1 '^- Orchestrator: ' $run_dir/board.md) == *'pane block:'* ]]; then
    # Rexにはagentの一覧が無いので、runningのtaskのblockごとに状態を読む。モデルは返らない。
    # errorは、止まっている点でidleと同じに扱う
    for slug in $slugs; do
        [[ ${field[$slug,Status]:-} == running && ${field[$slug,Worker]:-} =~ 'pane ([^ ]+)' ]] || continue
        state=$(zsh ${0:A:h}/rex.sh state $match[1])
        [[ $state == none ]] || pane_state[$match[1]]=${state/error/idle}
    done
else
    herdr agent list | jq -r '.result.agents[] | [.pane_id, .agent_status, .tokens.model // ""] | @tsv' |
        while IFS=$'\t' read -r pane state model; do
            pane_state[$pane]=$state
            pane_model[$pane]=$model
        done
fi

typeset -A label_of=(
    pending 未起動 working 作業中 blocked 入力待ち idle 待機中 unknown 不明
    no-pane pane無し needs-user 判断待ち done 完了
)
typeset -a rows tasks
told_done=0
for slug in $slugs; do
    board_status=${field[$slug,Status]:-}
    state=$board_status
    note=${field[$slug,Result]:-}
    pane=
    report_status=
    [[ -f $run_dir/$slug.md ]] && report_status=$(sed -n 's/^Status: *//p' $run_dir/$slug.md | head -1)

    case $board_status in
    pending)
        waiting=()
        for dep in ${(s:, :)field[$slug,Blocked_by]:-none}; do
            [[ $dep != none && ${field[$dep,Status]:-} != done ]] && waiting+=$dep
        done
        note=${waiting:+${(j:, :)waiting}待ち}
        ;;
    running)
        [[ ${field[$slug,Worker]:-} =~ 'pane ([^ ]+)' ]] && pane=$match[1]
        case ${pane_state[$pane]:-} in
        working | blocked | unknown) state=$pane_state[$pane] ;;
        idle | done) state=idle ;;
        *) state=no-pane ;;
        esac
        note=
        [[ $state != working && -n $report_status ]] && note="報告: $report_status"
        ;;
    done)
        if [[ ${field[$slug,Told]:-} == yes ]]; then
            ((told_done += 1))
            continue
        fi
        ;;
    esac
    label=${label_of[$state]:-${state:--}}
    [[ $state == done && $report_status == DONE_WITH_CONCERNS ]] && label='完了 (懸念あり)'

    started=
    elapsed=-
    if [[ -n ${field[$slug,Started]:-} ]]; then
        strftime -r -s started '%Y-%m-%d %H:%M' ${field[$slug,Started]}
        to=$EPOCHSECONDS
        [[ -n ${field[$slug,Finished]:-} ]] && strftime -r -s to '%Y-%m-%d %H:%M' ${field[$slug,Finished]}
        minutes=$(((to - started) / 60))
        ((minutes < 60)) && elapsed=${minutes}分 || elapsed=$((minutes / 60))時間$((minutes % 60))分
    fi

    ((${#note} > 80)) && note=${note[1,80]}…
    rows+="| $slug | ${field[$slug,Agent]:--} | $label | $elapsed | ${note//\|/\\|} |"

    # モデルは、boardで指定していればその値、していなければHerdrがworkerのpaneから読んだ値 (Rexでは空)
    agent=${field[$slug,Agent]:-}
    model=${pane_model[$pane]:-}
    [[ $agent == *:* ]] && model=${agent#*:}
    activity= activity_at=
    if [[ -f $run_dir/$slug.activity ]]; then
        activity=$(head -1 $run_dir/$slug.activity)
        activity_at=$(zstat +mtime $run_dir/$slug.activity)
    fi
    values=("$slug" "${agent%%:*}" "$model" "$state" "$started" "$activity" "$activity_at" "$note")
    tasks+=${(pj:\t:)values//$'\t'/ }
done

if (($#json)); then
    # 値の無い項目はnullにする。startedは起動した時刻、activity_atは直近の動作を書いた時刻で、どちらもUNIX秒
    print -rl -- $tasks | jq -Rn '
        def number: if . then tonumber else null end;
        {tasks: [inputs | select(. != "") | split("\t") | map(select(. != "") // null) | {
            slug: .[0], agent: .[1], model: .[2], state: .[3], started: (.[4] | number),
            activity: .[5], activity_at: (.[6] | number), note: .[7]
        }]}'
    exit 0
fi

if ((${#rows})); then
    print '| task | agent | 状態 | 経過 | 待ち・結果 |'
    print '| --- | --- | --- | --- | --- |'
    print -rl -- $rows
fi
((told_done)) && print "\n伝え済みの完了: ${told_done}件"
exit 0
