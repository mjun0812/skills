#!/usr/bin/env zsh
# boardへtaskを足し、フィールドを書き換える。
# orchestratorが書き換えのたびにその場でscriptを書くと、出力が増え、status.shが読む書式も揺れる。
# usage:
#   board.sh add <run-dir> <slug> [<名前>=<値> ...] <依頼文   taskを末尾に足す。依頼文はstdinから読む
#   board.sh set <run-dir> <slug> <名前>=<値> ...            taskのフィールドを書き換える。無ければ足す
#   board.sh set <run-dir> - <名前>=<値> ...                 boardの先頭 (Workers、Finishなど) を書き換える
#   board.sh request <run-dir> <slug> <依頼文                taskの依頼文を置き換える。依頼文はstdinから読む
#   board.sh ready <run-dir>                                 依存先がすべてdoneのpending taskのslugを1行ずつ出す
#   board.sh told <run-dir>                                  Told: noをすべてyesにする
# 値が `now` なら今の時刻を書く。
# exit: 0 = 書き換えた、2 = 使い方の誤り、3 = set・requestのtaskが無い・addのtaskが既にある
set -euo pipefail

me=${0:t}
usage() {
    print -u2 "usage: $me add|set <run-dir> <slug> [<名前>=<値> ...] | $me request <run-dir> <slug> | $me ready|told <run-dir>"
    exit 2
}

(($# >= 2)) && [[ -f $2/board.md ]] || usage
if [[ $1 == ready ]]; then
    (($# == 2)) || usage
    run_dir=$2
    source ${0:A:h}/tasks.sh
    for slug in $slugs; do
        if [[ ${field[$slug,Status]:-} == pending && -z ${waiting_for[$slug]} ]]; then
            print -r -- $slug
        fi
    done
    exit 0
fi

cmd=$1 run_dir=$2 board=$2/board.md
shift 2
now=$(date '+%Y-%m-%d %H:%M')
# boardに並べる順。ここに無い名前は末尾に足す
order=(Status Told Agent Effort Difficulty 'Model source' Kind Repository Branch Base 'Blocked by' For 'Requester state' Worker Run Report Started Finished Stops Result)

# orchestratorは複数のworkerへのdispatchを並列に出すので、読んでから書くまでを1 processずつにする。
# 並列に読んで書くと、先に書いたほうの書き換えが消える。lockはこのprocessが終わると外れる。
# 待ち時間の上限 (-t) は付けない。付けると再試行が1秒おきになり、同時に走る数が多いと時間切れが出る
zmodload zsh/system
: >>$board.lock
zsystem flock $board.lock
lines=("${(@f)$(<$board)}")

typeset -a names
typeset -A value
if [[ $cmd == (add|set|request) ]]; then
    (($# >= 1)) || usage
    slug=$1
    shift
    if [[ $cmd == add ]]; then
        names=(Status Told 'Blocked by' Stops)
        value=(Status pending Told yes 'Blocked by' none Stops 0)
    fi
    for pair; do
        [[ $pair == [A-Za-z]*=* ]] || usage
        name=${pair%%=*}
        names+=$name
        # 値は1行に収める (status.shは1行ずつ読む)
        value[$name]=${${pair#*=}//$'\n'/ }
        [[ $value[$name] == now ]] && value[$name]=$now
    done
fi

case $cmd in
add)
    ((${lines[(I)## $slug]} == 0)) || {
        print -u2 "$me: task $slug は既にある"
        exit 3
    }
    if [[ -n ${CODEX_THREAD_ID:-} ]] && ((${lines[(I)## *]} == 0)); then
        lines+=("- Codex thread: $CODEX_THREAD_ID")
    fi
    lines+=('' "## $slug" '')
    for name in $order ${names:|order}; do
        ((${names[(I)$name]})) && lines+="- $name: $value[$name]"
    done
    lines+=('' 'Request:' '')
    while IFS= read -r line; do
        lines+="${line:+    $line}"
    done
    ;;
set)
    (($#names)) || usage
    # taskの範囲は見出しの次の行から、次の見出しか依頼文の手前まで。`-` は最初の見出しの手前まで
    first=1
    if [[ $slug != - ]]; then
        first=${lines[(I)## $slug]}
        ((first)) || {
            print -u2 "$me: task $slug が無い"
            exit 3
        }
        ((first += 1))
    fi
    # 回答後すぐ停止するとwatchがworkingを観測できないので、受領ごとに回数を進める。
    if [[ ${value[Status]:-} == running ]]; then
        names+=Run
        value[Run]=1
        # この受領の後に報告が書き直されたかを report.sh が見分けられるよう、orchestratorが処理済みの報告の内容を控える。
        # 今の報告から取ると、受領したworkerが先に書き直していた場合に、新しい報告を処理済みと見なしてしまう
        names+=Report
        value[Report]=none
        [[ -f $run_dir/reports/$slug.read ]] && value[Report]=$(<$run_dir/reports/$slug.read)
    fi
    for name in ${(u)names}; do
        last=$first at=0 after=0
        for ((i = first; i <= $#lines; i++)); do
            [[ $lines[i] == ('## '*|Request:) ]] && break
            [[ $lines[i] =~ '^- ([A-Za-z ]+): (.*)$' ]] || continue
            last=$i found=$match[1]
            if [[ $found == $name ]]; then
                if [[ $name == Run ]]; then
                    value[Run]=$((match[2] + 1))
                fi
                at=$i
                break
            fi
            # 並び順で後ろにあるフィールドを見つけたら、その手前に足す
            ((after == 0 && ${order[(I)$name]} && ${order[(I)$found]} > ${order[(I)$name]})) && after=$i
        done
        if ((at)); then
            lines[at]="- $name: $value[$name]"
        elif ((after)); then
            lines[after]=("- $name: $value[$name]" "$lines[after]")
        else
            lines[last]=("$lines[last]" "- $name: $value[$name]")
        fi
    done
    ;;
request)
    (($# == 0)) || usage
    first=${lines[(I)## $slug]}
    ((first)) || {
        print -u2 "$me: task $slug が無い"
        exit 3
    }
    # 依頼文は `Request:` の行から、次の見出しの手前の空行まで
    at=0 last=$#lines
    for ((i = first + 1; i <= $#lines; i++)); do
        if [[ $lines[i] == '## '* ]]; then
            last=$((i - 1))
            break
        fi
        [[ $lines[i] == Request: ]] && at=$i
    done
    ((at)) || {
        print -u2 "$me: task $slug に依頼文が無い"
        exit 3
    }
    new=('Request:' '')
    while IFS= read -r line; do
        new+="${line:+    $line}"
    done
    ((last < $#lines)) && new+=''
    lines[at,last]=("${(@)new}")
    ;;
told)
    (($# == 0)) || usage
    lines=("${(@)lines/#%- Told: no/- Told: yes}")
    ;;
*) usage ;;
esac

print -rl -- "${(@)lines}" >$board.tmp
mv $board.tmp $board
