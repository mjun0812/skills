#!/usr/bin/env zsh
# 依頼元のworkerが報告の `## Request` に書いた文を、依頼先のtaskの依頼文としてboardに書く。
# 依頼文はworkerの出力である。orchestratorがコマンドに書き写すと、引用符や $() がorchestratorのshellで評価されるので、
# 報告ファイルからboardへ直接渡す。workerへ送るのは dispatch.sh が行う。
# 渡すときに依頼元のcheckoutの状態 (HEAD、未commit変更) を控え、check で、依頼先がそれを変えていないかを確かめる。
# 依頼先のworkerは依頼元のcheckoutで動き、変更しないことは依頼文でしか頼めないためである。
#
# usage: relay.sh request <run-dir> <依頼元のslug> <依頼先のslug> <依頼元のcheckout> [<名前>=<値> ...]
#        relay.sh check <run-dir> <依頼先のslug> <依頼元のcheckout>
# request: 依頼先のtaskが無ければ、Kind=tab と For=<依頼元のslug> を付けて足す。名前と値 (Agent、Effortなど) は board.sh add へ渡す。
#          あれば、依頼文を置き換える。
# check:   `unchanged` か `changed` を出力する。未追跡のファイルは、増減だけを見る。
# exit: 0 = 書いた・unchanged、1 = changed、2 = 使い方の誤り、
#       3 = 依頼元の報告に `## Request` の文が無い、4 = 依頼元か依頼先のtaskが、この依頼を渡せるものでない
set -euo pipefail

me=${0:t}
usage() {
    print -u2 "usage: $me request <run-dir> <from-slug> <to-slug> <from-checkout> [<name>=<value> ...] | $me check <run-dir> <to-slug> <from-checkout>"
    exit 2
}
(($# >= 2)) && [[ -f $2/board.md ]] || usage
command=$1 run_dir=$2
shift 2
source ${0:A:h}/tasks.sh

# HEAD、未commit変更の一覧、追跡しているファイルの変更の内容をまとめた値
state_of() {
    {
        git -C $1 rev-parse HEAD
        git -C $1 status --porcelain
        git -C $1 diff HEAD
    } | cksum
}

case $command in
request)
    (($# >= 3)) || usage
    from=$1 to=$2 checkout=$3
    shift 3
    [[ -n ${field[$from,Status]:-} ]] || {
        print -u2 "$me: task $from が無い"
        exit 4
    }
    # 依頼先からの依頼を渡すと、中継の根拠がユーザーの依頼ではなくworkerの文になる
    [[ -z ${field[$from,For]:-} ]] || {
        print -u2 "$me: task $from は依頼先なので、その依頼は渡さない"
        exit 4
    }
    text=$(awk 'found { print } /^## Request[[:space:]]*$/ { found = 1 }' $run_dir/reports/$from.md)
    [[ $text == *[![:space:]]* ]] || {
        print -u2 "$me: $from の報告に ## Request の文が無い"
        exit 3
    }
    state=$(state_of $checkout)
    if [[ -n ${field[$to,Status]:-} ]]; then
        [[ ${field[$to,For]:-} == $from ]] || {
            print -u2 "$me: task $to は $from の依頼先ではない"
            exit 4
        }
        (($# == 0)) || usage
        print -r -- $text | zsh ${0:A:h}/board.sh request $run_dir $to
        zsh ${0:A:h}/board.sh set $run_dir $to "Requester state=$state"
    else
        print -r -- $text | zsh ${0:A:h}/board.sh add $run_dir $to Kind=tab For=$from "Requester state=$state" "$@"
    fi
    ;;
check)
    (($# == 2)) || usage
    to=$1 checkout=$2
    if [[ $(state_of $checkout) == ${field[$to,Requester_state]:-} ]]; then
        print unchanged
    else
        print changed
        exit 1
    fi
    ;;
*) usage ;;
esac
