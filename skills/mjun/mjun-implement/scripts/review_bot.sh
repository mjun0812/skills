#!/usr/bin/env zsh
# PRを自動でレビューするbot (GitHub App) を見つけ、レビューが終わるのを待つ。
# 扱うのは、どのcommitのレビューが終わったかを読めるbotだけである。
#   codex: PRのコメントに埋め込まれた codex-review-state
#   cubic: commitのcheck run
# usage: review_bot.sh detect
#        review_bot.sh wait <PRのURL> <commitのSHA> [<上限の分数。既定15>]
#   detect: 現在のrepositoryの直近10件のPRをレビューしたbotを、1行ずつ出力する。無ければ何も出力しない
#   wait:   そのcommitのレビューが終わるまで待つ。stdoutは次のどれか
#           done <n> = 終わった。nは、そのcommitにbotが付けた未解決のinline threadの件数
#           running  = 上限まで待ってもレビューの途中
#           none     = 上限まで待ってもレビューが始まらない
# exit: 0 = 成功・done、1 = running・none、2 = 使い方の誤り、その他 = ghかjqの失敗
set -euo pipefail

me=${0:t}
usage() {
    print -u2 "usage: $me detect | $me wait <pr-url> <sha> [<minutes>]"
    exit 2
}

# 入力は comments と、commitの checkSuites を持つobject。botごとに {bot, sha, running} を返す。
# cubicは、実行しなかったcommitにもSKIPPEDのcheckを残すことがあるので除く
bots='
def codex: [.comments.nodes[] | select(.author.login == "chatgpt-codex-connector") | .body
    | capture("codex-review-state:v1 (?<state>\\{.*?\\}) -->") | .state | fromjson]
    | last // empty
    | {bot: "codex", sha: .code_review.commit_sha,
       running: (.code_review.status != "completed" or .security_review.status == "running")};
def cubic($commit): $commit.checkSuites.nodes[] | select(.app.slug == "cubic-dev-ai") | .checkRuns.nodes[]
    | select(.conclusion != "SKIPPED")
    | {bot: "cubic", sha: $commit.oid, running: (.status != "COMPLETED")};
'
checks='oid checkSuites(first: 50) { nodes { app { slug } checkRuns(first: 5) { nodes { status conclusion } } } }'

command=${1:-}
(($#)) && shift
case $command in
detect)
    (($# == 0)) || usage
    gh api graphql -F owner='{owner}' -F name='{repo}' -f query="
        query(\$owner: String!, \$name: String!) { repository(owner: \$owner, name: \$name) {
            pullRequests(last: 10) { nodes {
                comments(first: 50) { nodes { author { login } body } }
                commits(last: 1) { nodes { commit { $checks } } }
            } }
        } }" |
        jq -r "$bots"'[.data.repository.pullRequests.nodes[] | codex, cubic(.commits.nodes[].commit) | .bot] | unique[]'
    ;;
wait)
    (($# == 2 || $# == 3)) && [[ $1 == https://github.com/*/*/pull/<-> ]] || usage
    parts=(${(s:/:)1})
    sha=$2 deadline=$((SECONDS + ${3:-15} * 60))
    while true; do
        state=$(gh api graphql -F owner=$parts[3] -F name=$parts[4] -F number=$parts[6] -F sha=$sha -f query="
            query(\$owner: String!, \$name: String!, \$number: Int!, \$sha: GitObjectID!) { repository(owner: \$owner, name: \$name) {
                object(oid: \$sha) { ... on Commit { $checks } }
                pullRequest(number: \$number) {
                    comments(first: 100) { nodes { author { login } body } }
                    reviewThreads(last: 100) { nodes { isResolved comments(first: 1) { nodes { author { __typename } originalCommit { oid } } } } }
                }
            } }" |
            jq -r --arg sha $sha "$bots"'
                .data.repository | .object as $commit | .pullRequest
                | [codex, cubic($commit) | select(.sha == $sha) | .running] as $running
                | [.reviewThreads.nodes[] | select(.isResolved | not) | .comments.nodes[0]
                    | select(.author.__typename == "Bot" and .originalCommit.oid == $sha)] as $findings
                | if $running == [] then "none" elif any($running[]; .) then "running" else "done \($findings | length)" end')
        [[ $state == done* ]] && print -r -- $state && exit 0
        ((SECONDS >= deadline)) && print -r -- $state && exit 1
        # 指摘が無いときのCodexはコメントを書き換えるだけでeventが届かないので、1分ごとに読み直す
        gh event listen --resource $1 --event com.github.pull_request.review.submitted.v1,com.github.pull_request.check_suite.status.changed.v1 --timeout 1m >/dev/null 2>&1 || (($? == 8))
    done
    ;;
*) usage ;;
esac
