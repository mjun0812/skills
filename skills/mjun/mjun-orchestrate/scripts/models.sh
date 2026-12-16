#!/usr/bin/env zsh
# CLIのモデル一覧を、起動に使えるIDと判明したメタデータのJSON配列にする。
set -euo pipefail

codex_pages() (
    coproc codex app-server --listen stdio://
    local server=$! response cursor=null
    trap 'kill $server 2>/dev/null || :; wait $server || :' EXIT
    print -rp -- '{"id":1,"method":"initialize","params":{"clientInfo":{"name":"mjun-orchestrate","version":"1"}}}'
    codex_response 1 >/dev/null || return 1
    print -rp -- '{"method":"initialized"}'

    while true; do
        print -rp -- "$(jq -cn --argjson cursor "$cursor" '{id: 2, method: "model/list", params: {includeHidden: false, cursor: $cursor}}')"
        response=$(codex_response 2) || return 1
        jq -ce '.data' <<<$response || return 1
        cursor=$(jq -c '.nextCursor' <<<$response)
        [[ $cursor != null ]] || break
    done
)

codex_response() {
    local line response
    while IFS= read -rp -t 20 line; do
        if response=$(jq -ce --argjson id "$1" 'select(.id == $id)' <<<$line); then
            jq -ce '.result' <<<$response
            return
        fi
    done
    return 1
}

models_for() {
    case $1 in
    codex)
        codex_pages | jq -cs '
            add | map(select(.hidden != true) | {
                id, name: .displayName, description,
                efforts: [.supportedReasoningEfforts[]?.reasoningEffort],
                defaultEffort: .defaultReasoningEffort, isDefault
            })'
        ;;
    claude)
        print -r -- '{"type":"control_request","request_id":"models","request":{"subtype":"initialize"}}' |
            claude -p --input-format stream-json --output-format stream-json --verbose --no-session-persistence --strict-mcp-config --tools '' |
            jq -cs '
                [.[] | select(.type == "control_response" and .response.request_id == "models")
                    | .response.response.models[]?] |
                (first(.[] | select(.value == "default") | .resolvedModel // .value) // null) as $default |
                group_by(.resolvedModel // .value) |
                map(sort_by(.value == "default") | first | (.resolvedModel // .value) as $id | {
                    id: $id, name: .displayName, description,
                    efforts: (.supportedEffortLevels // []), defaultEffort: null,
                    isDefault: (if $default == null then null else $id == $default end)
                })'
        ;;
    opencode)
        opencode models | jq -Rsc '
            split("\n") | map(select(test("^[^/[:space:]]+/[^[:space:]]+$")) | {
                id: ., name: ., description: null, efforts: [], defaultEffort: null, isDefault: null
            })'
        ;;
    agy)
        agy models | jq -Rsc '
            split("\n") | map(split("\t") | select(length == 2 and .[0] != "" and .[1] != "") | {
                id: .[0], name: .[1], description: null, efforts: [], defaultEffort: null, isDefault: null
            })'
        ;;
    esac
}

if (($# != 1)) || [[ $1 != (codex|claude|opencode|agy) ]]; then
    print -u2 -r -- "usage: ${0:t} codex|claude|opencode|agy (requested: ${1:-})"
    exit 2
fi

if ! models=$(models_for "$1") || ! jq -ce 'select(length > 0)' <<<$models; then
    print -u2 -r -- "${0:t}: $1 のモデル候補を取得できない"
    exit 1
fi
