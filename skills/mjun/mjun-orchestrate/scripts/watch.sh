#!/usr/bin/env zsh
# workerのどれかが作業を止めるまで待ち、止まったtaskを出力する。orchestratorがbackgroundで1本だけ動かす。
# backgroundの処理が終わるたびにorchestratorのturnが始まり、ユーザーとの会話に割り込む。
# workerごとにwaitを張ると、workerが作業へ戻ったときにもtimeoutでも終わるので、返るのは作業から止まったときだけにする。
# 数秒以内に止まったworkerは、まとめて1回で返す。
#
# 見るのは、boardの Status が running か needs-user で、Worker に pane があるtaskである。
# boardを毎回読み直すので、動いている間に起動したworkerも見る。
# 返すときに各taskの状態を <run-dir>/watch.seen に書き、次に起動したwatch.shはそれと比べる。
# そのため、返したworkerを同じ変化でもう一度返すことはなく、返してから次を起動するまでに止まったworkerはすぐ返る。
#
# usage: watch.sh <run-dir>
# 出力: 止まったtaskごとに `<slug> <state>` の行。stateはHerdrかRexが返すもので、agentがいなければ none。
#       同じrun dirで別のwatch.shが動いていれば `already-watching`、boardに Ended があれば `ended` を出力して終わる。
# exit: 0 = 出力した、2 = 使い方の誤り、その他 = herdr・rex・jqの失敗
set -euo pipefail
zmodload zsh/datetime

(($# == 1)) && [[ -f $1/board.md ]] || {
    print -u2 "usage: ${0:t} <run-dir>"
    exit 2
}
run_dir=$1 board=$1/board.md
interval=2 settle=3

pidfile=$run_dir/watch.pid
if [[ -f $pidfile ]] && [[ $(ps -o command= -p $(<$pidfile) 2>/dev/null) == *watch.sh* ]]; then
    print already-watching
    exit 0
fi
print $$ >$pidfile

# 前回返したときの状態。無いtaskは作業中だったものとして比べる
typeset -A seen
[[ -f $run_dir/watch.seen ]] && while IFS=$'\t' read -r slug state; do
    seen[$slug]=$state
done <$run_dir/watch.seen

rex=0
[[ $(grep -m1 '^- Orchestrator: ' $board) == *'pane block:'* ]] && rex=1

first=0
while true; do
    if grep -q '^- Ended: ' $board; then
        print ended
        exit 0
    fi

    typeset -A pane_of=() state_of=()
    slug= board_status=
    while IFS= read -r line; do
        if [[ $line == '## '* ]]; then
            slug=${line#\#\# } board_status=
        elif [[ $line =~ '^- Status: (.*)$' ]]; then
            board_status=$match[1]
        elif [[ -n $slug && $board_status == (running|needs-user) && $line =~ '^- Worker: .* pane ([^ ]+)' ]]; then
            pane_of[$slug]=$match[1]
        fi
    done <$board

    if ((rex)); then
        for slug in ${(k)pane_of}; do
            state_of[$slug]=$(zsh ${0:A:h}/rex.sh state $pane_of[$slug])
        done
    else
        typeset -A agent_state=()
        herdr agent list | jq -r '.result.agents[] | [.pane_id, .agent_status] | @tsv' |
            while IFS=$'\t' read -r pane state; do
                agent_state[$pane]=$state
            done
        for slug in ${(k)pane_of}; do
            state_of[$slug]=${agent_state[$pane_of[$slug]]:-none}
        done
    fi

    # doneとidleはどちらも止まっている。Herdrはpaneを見たclientでdoneをidleに変え、Rexの error は失敗して止まった状態である
    typeset -A class=()
    changed=()
    for slug in ${(k)state_of}; do
        class[$slug]=${state_of[$slug]/(done|error)/idle}
        if [[ $class[$slug] == working ]]; then
            seen[$slug]=working
        elif [[ $class[$slug] != ${seen[$slug]:-working} ]]; then
            changed+=$slug
        fi
    done

    if ((! $#changed)); then
        first=0
    elif ((! first)); then
        first=$EPOCHSECONDS
    elif ((EPOCHSECONDS - first >= settle)); then
        for slug in ${(ko)class}; do
            print -r -- "$slug"$'\t'"$class[$slug]"
        done >$run_dir/watch.seen
        for slug in ${(o)changed}; do
            print -r -- "$slug $state_of[$slug]"
        done
        exit 0
    fi
    sleep $interval
done
