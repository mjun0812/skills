#!/usr/bin/env zsh
# 常駐worker (taskが終わっても閉じず、会話を消して次のtaskを受けるworker) を扱う。
# 小さなtaskでは、paneの作成とagentの起動・終了が作業そのものより長くかかるので、ファイルの内容を書かないtaskを1体のworkerに順に渡す。
# 常駐workerは、boardの先頭の `Persistent worker` に `<worker名> / pane <pane-id> / <Agent> / <Effort>` の形で記録する。Effortが無ければ `-` と書く。
#
# usage: persistent.sh pick <run-dir> <slug>
#        persistent.sh start <run-dir> <pane-id|block-id> <Agent> [<Effort>]
#        persistent.sh release <run-dir>
# pick:    taskを常駐workerへ渡せるかを出力する。
#          `use <pane-id>`   = 常駐workerが空いている。dispatch.sh の3つ目の引数に <pane-id> を渡す
#          `start`           = 常駐workerがいない。paneを作って start で起動し、もう一度 pick を実行する
#          `separate <理由>` = 渡せない。taskごとのworkerを起動する。理由は、kind (tabでない)、relay (Forがある)、repository (taskにRepositoryがある)、
#                              agent (taskか、boardの `Workers` のagent種別がclaudeでない)、
#                              settings (AgentかEffortが常駐workerと違う)、busy (ほかのtaskを受けているか、止まっていない) のどれか
# start:   paneを常駐workerとして、渡されたAgentとEffortと一緒にboardに記録し、その設定で launch.sh を実行する。出力とexitは launch.sh と同じ
# release: 常駐workerの会話を `/clear` で消す。`cleared` か `not-cleared` を出力する。
#          workerが起動したbackground shellは `/clear` では止まらず、残っている間はworkerの状態がidleにならない
# exit: 0 = use・start・separate・cleared、1 = not-cleared、2 = 使い方の誤り・対象のtaskか常駐workerの記録が無い、その他 = launch.sh・herdr・rex・jqの失敗
set -euo pipefail

me=${0:t}
usage() {
    print -u2 "usage: $me pick <run-dir> <slug> | $me start <run-dir> <pane-id> <Agent> [<Effort>] | $me release <run-dir>"
    exit 2
}
(($# >= 2)) && [[ -f $2/board.md ]] || usage
command=$1 run_dir=$2 scripts=${0:A:h}
shift 2
source $scripts/tasks.sh

orchestrator=$(grep -m1 '^- Orchestrator: ' $run_dir/board.md)
rex=0
[[ $orchestrator == *'pane block:'* ]] && rex=1
record=("${(@s: / :)$(sed -n 's/^- Persistent worker: //p' $run_dir/board.md)}")
name=${record[1]:-} pane=${${record[2]:-}#pane }

# 常駐workerの今の状態。agentが動いていなければ none
state_now() {
    if ((rex)); then
        zsh $scripts/rex.sh state $pane
        return
    fi
    local info
    info=$(herdr agent get $name 2>/dev/null) || info='{}'
    jq -r '.result.agent.agent_status // "none"' <<<$info
}

case $command in
pick)
    (($# == 1)) || usage
    task=$1
    [[ -n ${field[$task,Status]:-} ]] || {
        print -u2 "$me: task $task が無い"
        exit 2
    }
    separate() {
        print "separate $1"
        exit 0
    }
    [[ ${field[$task,Kind]:-} == tab ]] || separate kind
    # 依頼先は、次の依頼を受けるまで経緯を持ったまま残す
    [[ -z ${field[$task,For]:-} ]] || separate relay
    # 常駐workerはセッションのrepositoryで動いている
    [[ -z ${field[$task,Repository]:-} ]] || separate repository
    # 会話を消す操作を `/clear` に決めている
    [[ ${field[$task,Agent]:-} == claude(|:*) ]] || separate agent
    if [[ -z $pane || $(state_now) == none ]]; then
        # 常駐workerは `Workers` の設定で起動する
        [[ $(sed -n 's/^- Workers: //p' $run_dir/board.md) == claude* ]] || separate agent
        print start
        exit 0
    fi
    # 起動した後はモデルを変えられない
    [[ $record[3] == $field[$task,Agent] && $record[4] == ${field[$task,Effort]:--} ]] || separate settings
    for slug in $slugs; do
        [[ $slug != $task && ${field[$slug,Status]:-} == (running|needs-user) && ${field[$slug,Worker]:-} =~ 'pane ([^ ]+)' && $match[1] == $pane ]] &&
            separate busy
    done
    [[ $(state_now) == (idle|done) ]] || separate busy
    print "use $pane"
    ;;
start)
    (($# == 2 || $# == 3)) || usage
    [[ $2 == claude(|:*) ]] || {
        print -u2 "$me: 常駐workerにできるagentはclaudeだけである"
        exit 2
    }
    [[ $orchestrator =~ '^- Orchestrator: ([^ ]+) ' ]] || {
        print -u2 "$me: boardのOrchestratorから名前を読めない"
        exit 2
    }
    name=$match[1]-persistent
    zsh $scripts/board.sh set $run_dir - "Persistent worker=$name / pane $1 / $2 / ${3:--}"
    exec zsh $scripts/launch.sh $run_dir - $name $1
    ;;
release)
    (($# == 0)) || usage
    [[ -n $pane ]] || {
        print -u2 "$me: boardに常駐workerの記録が無い"
        exit 2
    }
    if ((rex)); then
        zsh $scripts/rex.sh prompt $pane /clear >/dev/null || true
        zsh $scripts/rex.sh wait $pane --until idle --timeout 10000 >/dev/null || true
    else
        herdr agent prompt $name /clear >/dev/null
        herdr agent wait $name --until idle --timeout 10000 >/dev/null 2>&1 || true
    fi
    if [[ $(state_now) == idle ]]; then
        print cleared
    else
        print not-cleared
        exit 1
    fi
    ;;
*) usage ;;
esac
