#!/usr/bin/env bash
# Call the paid X API read endpoints through xurl with a fixed, low-cost request.
#
# Usage:
#   xapi_read.sh search "<query>" [count] [options]   # full-archive search, newest first (count: 10-500)
#   xapi_read.sh bookmarks [count]                    # your bookmarks (count: 1-100)
#   xapi_read.sh likes [count]                        # posts you liked (count: 5-100)
#
# Search options (use either time bounds or post IDs):
#   --start-time <time>   oldest post time, ISO 8601 UTC (default: one year ago)
#   --end-time <time>     newest post time, ISO 8601 UTC
#   --since-id <id>       only posts newer than this post ID
#   --until-id <id>       only posts older than this post ID
#   --next-token <token>  next page; pass meta.next_token with the same query and options
#
# count defaults to 10. Output: the raw X API JSON response.
#
# The xurl shortcut commands (xurl search / bookmarks / likes) are not used because
# they request expansions=author_id, and expanded user objects may be billed as
# separate reads. This script requests post objects only.

set -euo pipefail

FIELDS="tweet.fields=created_at,lang,public_metrics,author_id"

usage() {
    sed -n '4,14p' "$0" | sed 's/^# \{0,1\}//' >&2
    exit 2
}

[[ $# -ge 1 ]] || usage
COMMAND="$1"
shift

case "$COMMAND" in
search)
    positional=()
    range=""
    default_start=1
    while [[ $# -gt 0 ]]; do
        case "$1" in
        --start-time)
            range+="&start_time=$2"
            default_start=0
            shift 2
            ;;
        --end-time)
            range+="&end_time=$2"
            shift 2
            ;;
        --since-id)
            range+="&since_id=$2"
            default_start=0
            shift 2
            ;;
        --until-id)
            range+="&until_id=$2"
            default_start=0
            shift 2
            ;;
        --next-token)
            range+="&next_token=$2"
            shift 2
            ;;
        *)
            positional+=("$1")
            shift
            ;;
        esac
    done
    [[ ${#positional[@]} -ge 1 ]] || usage
    query=$(jq -rn --arg q "${positional[0]}" '$q | @uri')
    # The API rejects start_time together with since_id or until_id.
    # The default is rounded to the day so that it stays the same across pages.
    if [[ $default_start -eq 1 ]]; then
        range+="&start_time=$(jq -rn 'now - 365 * 86400 | strftime("%Y-%m-%dT00:00:00Z")')"
    fi
    xurl "/2/tweets/search/all?query=$query&max_results=${positional[1]:-10}&sort_order=recency$range&$FIELDS"
    ;;
bookmarks | likes)
    if [[ $COMMAND == "bookmarks" ]]; then
        resource="bookmarks"
    else
        resource="liked_tweets"
    fi
    users="/2/users"
    me=$(xurl "$users/me" | jq -er '.data.id')
    xurl "$users/$me/$resource?max_results=${1:-10}&$FIELDS"
    ;;
*)
    usage
    ;;
esac
