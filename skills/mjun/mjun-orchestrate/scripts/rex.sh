#!/usr/bin/env zsh
# Rexのblockで動くworkerに対して、Herdrなら `herdr agent` の1コマンドで済む操作を行う。
# Rexには、agentの起動を待つ、依頼を送って受領を確かめる、状態の変化を待つコマンドが無い。
# agentの状態は、agentが端末へ報告したもの (OSC 7501) を `rex block call program_status` で読む。
# usage: rex.sh state <block>
#        rex.sh states <block>...
#        rex.sh msg <block>
#        rex.sh start <block> <agentのコマンドライン>
#        rex.sh prompt <block> <text>
#        rex.sh wait <block> [--until <state>]... [--timeout <ms>]
# state:  idle | working | blocked | done | error | none (agentが動いていない)
# states: 引数のblockごとに `<block>\t<state>` を1行ずつ出力する
#   msg:    agentが状態と一緒に報告した文を出力する。報告していなければ空行を出力する
#   start:  shellのblockでagentを起動する。stdoutは `ready` (idleになった) か `not-ready` (60秒待ってもidleにならない)
#   prompt: textを貼り付けてEnterを押す。stdoutは `received` (送った後に状態が変わった)、
#           `sent` (15秒待っても状態が変わらない)、`blocked` (質問かdialogの画面なので送らなかった) のどれか
#   wait:   状態が --until のどれかになるまで待ち、その状態を出力する。--until の既定は、working以外のすべて。
#           --timeout を過ぎたら、今の状態を出力して終わる。省略すると待ち続ける
# exit: 0 = ready・received・sent・待った状態になった、1 = not-ready・blocked・timeout、2 = 使い方の誤り、その他 = rexかjqの失敗
set -euo pipefail
zmodload zsh/datetime

me=${0:t}
usage() {
    print -u2 "usage: $me state <block> | $me states <block>... | $me msg <block> | $me start <block> <command-line> | $me prompt <block> <text> | $me wait <block> [--until <state>]... [--timeout <ms>]"
    exit 2
}
(($# >= 2)) || usage
command=$1 block=$2
shift 2

# blockのIDはsessionも指すので、workerが別のsessionにいても届く
target=(-s $block -b $block)

# agentの状態だけを出力する
state_of() {
    local current=$(status_of)
    print -r -- ${current%%$'\t'*}
}

# `<state>\t<報告した時刻>\t<報告した文>` を出力する。agentが動いていない、またはblockが無ければ `none` で残りは空
status_of() {
    local records pid state at msg tab=$'\t' found=$'none\t\t'
    records=$(rex block call $target program_status 2>/dev/null) || {
        print -r -- $found
        return
    }
    # 終了したagentのdoneとerrorの記録は端末に残るので、報告したprocessが生きている記録だけを見る。
    # 配下の処理の記録が並ぶことがあるので、入力待ち、作業中、それ以外の順に選ぶ
    while IFS=$'\t' read -r pid state at msg; do
        ((pid > 0)) && kill -0 $pid 2>/dev/null || continue
        case $state in
        blocked)
            found=$state$tab$at$tab$msg
            break
            ;;
        working) found=$state$tab$at$tab$msg ;;
        *) [[ $found == none* ]] && found=$state$tab$at$tab$msg ;;
        esac
    done < <(jq -r '(.records // [])[] | [(.owner.pid // 0), (.state // ""), (.updated_at // ""), (.msg // "")] | @tsv' <<<$records)
    print -r -- $found
}

# 複数のblockの状態を1回のrex呼び出しでまとめて取得し、`<block>\t<state>` を出力する
states_of() {
    local args all blk pid state
    local lua='
local wanted = {}
local remaining = 0
for _, id in ipairs(rex.args.blocks) do
  if not wanted[id] then
    wanted[id] = true
    remaining = remaining + 1
  end
end
local out = {}
for _, s in ipairs((rex.call("session.list") or {}).sessions or {}) do
  if remaining == 0 then break end
  if pcall(rex.call, "session.attach", { session_id = s.session_id }) then
    local blks = rex.session.list_blocks({ session_id = s.session_id })
    for _, b in ipairs((blks and blks.blocks) or {}) do
      if wanted[b.block_id] then
        wanted[b.block_id] = nil
        remaining = remaining - 1
        local ok, res = pcall(
          rex.block.call,
          "com.superlogical.terminal",
          "program_status",
          { session_id = s.session_id, block_id = b.block_id }
        )
        if ok and res then out[b.block_id] = res end
      end
    end
  end
end
return out
'
    args=$(jq -nc --args '{blocks: $ARGS.positional}' -- "$@")
    all=$(rex do -e "$lua" --args "$args" --json)

    typeset -A found=()
    while IFS=$'\t' read -r blk pid state; do
        [[ -n $blk ]] || continue
        ((pid > 0)) && kill -0 $pid 2>/dev/null || continue
        case $state in
        blocked) found[$blk]=blocked ;;
        working) [[ ${found[$blk]:-} != blocked ]] && found[$blk]=working ;;
        *) [[ -z ${found[$blk]:-} ]] && found[$blk]=$state ;;
        esac
    done < <(
        jq -r 'to_entries[] | .key as $b | (.value.records // [])[] | [$b, (.owner.pid // 0), (.state // "")] | @tsv' <<<$all
    )
    for blk in "$@"; do
        print -r -- "$blk"$'\t'"${found[$blk]:-none}"
    done
}

# 状態が変わるまで待つ。$1は待つ前の `status_of` の出力、$2は待つ秒数
changed_from() {
    local before=$1 deadline=$((EPOCHREALTIME + $2))
    while ((EPOCHREALTIME < deadline)); do
        [[ $(status_of) != $before ]] && return 0
        sleep 0.5
    done
    return 1
}

case $command in
state)
    (($# == 0)) || usage
    state_of
    ;;
states)
    states_of "$block" "$@"
    ;;
msg)
    (($# == 0)) || usage
    current=$(status_of)
    print -r -- ${current##*$'\t'}
    ;;
start)
    (($# == 1)) || usage
    rex send $target $1
    rex send-key $target enter
    deadline=$((EPOCHREALTIME + 60))
    while ((EPOCHREALTIME < deadline)); do
        state=$(state_of)
        [[ $state == idle ]] && print ready && exit 0
        [[ $state == blocked ]] && break
        sleep 1
    done
    print not-ready
    exit 1
    ;;
prompt)
    (($# == 1)) || usage
    before=$(status_of)
    if [[ $before == blocked* ]]; then
        print blocked
        exit 1
    fi
    rex api call -s $block block.event \
        "$(jq -n --arg block $block --arg text $1 '{block_id: $block, event: {type: "paste", payload: {text: $text}}}')" >/dev/null
    # Codexは、貼り付けの直後のEnterを改行として受け取る
    sleep 0.5
    rex send-key $target enter
    changed_from $before 15 && print received || print sent
    ;;
wait)
    zparseopts -D -E -F -- -until+:=until -timeout:=timeout 2>/dev/null || usage
    (($# == 0)) || usage
    states=(${until:#--until})
    (($#states)) || states=(idle blocked done error none)
    deadline=
    (($#timeout)) && deadline=$((EPOCHREALTIME + timeout[2] / 1000.0))
    while true; do
        state=$(state_of)
        ((states[(Ie)$state])) && print $state && exit 0
        if [[ -n $deadline ]] && ((EPOCHREALTIME >= deadline)); then
            print $state
            exit 1
        fi
        sleep 2
    done
    ;;
*) usage ;;
esac
