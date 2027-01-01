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
        [[ $(grep -m1 '^- Orchestrator: ' $board || true) == *"pane $pane[2]"[,\)]* ]] || continue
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

source ${0:A:h}/tasks.sh

typeset -A pane_state pane_model
if [[ $(grep -m1 '^- Orchestrator: ' $run_dir/board.md || true) == *'pane block:'* ]]; then
    # Rexにはagentの一覧が無いので、runningのtaskのblockを1回の呼び出しでまとめて読む。モデルは返らない。
    # errorは、止まっている点でidleと同じに扱う
    typeset -a rex_blocks=()
    for slug in $slugs; do
        [[ ${field[$slug,Status]:-} == running && ${field[$slug,Worker]:-} =~ 'pane ([^ ]+)' ]] || continue
        rex_blocks+=$match[1]
    done
    if (($#rex_blocks)); then
        states_out=$(zsh -f ${0:A:h}/rex.sh states $rex_blocks)
        while IFS=$'\t' read -r pane state; do
            if [[ -n $pane && $state != none ]]; then
                pane_state[$pane]=${state/error/idle}
            fi
        done <<<$states_out
    fi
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
typeset -a rows tasks next_steps
told_done=0
for slug in $slugs; do
    board_status=${field[$slug,Status]:-}
    state=$board_status
    note=${field[$slug,Result]:-}
    pane=
    report_status=
    [[ -f $run_dir/reports/$slug.md ]] && report_status=$(sed -n '/^Status: */{s///;p;q;}' $run_dir/reports/$slug.md)

    case $board_status in
    pending)
        note=${waiting_for[$slug]:+${waiting_for[$slug]}待ち}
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
        if ((! $#json)) && [[ -f $run_dir/reports/$slug.md ]]; then
            while IFS= read -r proposal; do
                next_steps+=("- $slug (担当はユーザー、未実施) $proposal")
            done < <(awk '/^## / { next_section = ($0 ~ /^## Next[[:space:]]*$/); next } next_section && NF { sub(/^[[:space:]]*- /, ""); if (NF) print }' "$run_dir/reports/$slug.md")
        fi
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
    # モデルの指定が無いtaskは、Herdrがpaneから読んだ値があれば表示する。
    agent=${field[$slug,Agent]:-}
    model=${pane_model[$pane]:-}
    [[ $agent == *:* ]] && model=${agent#*:}
    agent=${agent%%:*}
    effort=${field[$slug,Effort]:-}
    difficulty=${field[$slug,Difficulty]:-}
    rows+="| $slug | ${agent:--} | ${${model:--}//\|/\\|} | ${effort:--} | ${difficulty:--} | $label | $elapsed | ${note//\|/\\|} |"

    activity= activity_at=
    if [[ -f $run_dir/reports/$slug.activity ]]; then
        activity=$(head -1 $run_dir/reports/$slug.activity)
        activity_at=$(zstat +mtime $run_dir/reports/$slug.activity)
    fi
    values=("$slug" "$agent" "$model" "$state" "$started" "$activity" "$activity_at" "$note" "$effort" "$difficulty")
    tasks+=${(pj:\t:)values//[$'\t\r\n']/ }
done

if (($#json)); then
    # 値の無い項目はnullにする。startedは起動した時刻、activity_atは直近の動作を書いた時刻で、どちらもUNIX秒
    print -rl -- $tasks | jq -Rn '
        def number: if . then tonumber else null end;
        {tasks: [inputs | select(. != "") | split("\t") | map(select(. != "") // null) | {
            slug: .[0], agent: .[1], model: .[2], state: .[3], started: (.[4] | number),
            activity: .[5], activity_at: (.[6] | number), note: .[7], effort: .[8], difficulty: .[9]
        }]}'
    exit 0
fi

if ((${#rows})); then
    print '| task | agent | model | effort | 難易度 | 状態 | 経過 | 待ち・結果 |'
    print '| --- | --- | --- | --- | --- | --- | --- | --- |'
    print -rl -- $rows
fi
if ((${#next_steps})); then
    print -r -- $'\nworkerからの提案'
    print -rl -- $next_steps
fi
((told_done)) && print "\n伝え済みの完了: ${told_done}件"
exit 0
