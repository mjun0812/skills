#!/usr/bin/env bash
# Read an X post whose URL or ID is known, without calling the paid X API.
#
# Usage:
#   read_post.sh [--thread] <post-url-or-id>
#
# Tries FxTwitter, then vxTwitter, then the official oEmbed endpoint, and prints
# the first successful response as {"source": ..., "post": ...}.
# With --thread, FxTwitter also returns the rest of the thread as "thread".

set -euo pipefail

THREAD=0
TARGET=""

while [[ $# -gt 0 ]]; do
    case "$1" in
    --thread)
        THREAD=1
        shift
        ;;
    *)
        TARGET="$1"
        shift
        ;;
    esac
done

if [[ $TARGET =~ status(es)?/([0-9]+) ]]; then
    ID="${BASH_REMATCH[2]}"
elif [[ $TARGET =~ ^[0-9]+$ ]]; then
    ID="$TARGET"
else
    echo "Usage: read_post.sh [--thread] <post-url-or-id>" >&2
    exit 2
fi

fetch() {
    curl -fsSL -m 20 "$1"
}

if [[ $THREAD -eq 1 ]]; then
    fx_path="thread"
    fx_filter='{source: "fxtwitter", post: .status, thread: .thread}'
else
    fx_path="status"
    fx_filter='{source: "fxtwitter", post: .status}'
fi

# FxTwitter answers some failures with HTTP 200 and the real status in "code".
if body=$(fetch "https://api.fxtwitter.com/2/$fx_path/$ID") &&
    jq -e '.code == 200 and .status != null' <<< "$body" > /dev/null 2>&1; then
    jq "$fx_filter" <<< "$body"
    exit 0
fi
echo "fxtwitter failed, trying vxtwitter" >&2

if body=$(fetch "https://api.vxtwitter.com/i/status/$ID") &&
    jq -e '.tweetID != null' <<< "$body" > /dev/null 2>&1; then
    jq '{source: "vxtwitter", post: .}' <<< "$body"
    exit 0
fi
echo "vxtwitter failed, trying oembed" >&2

if body=$(fetch "https://publish.x.com/oembed?url=https://x.com/i/status/$ID&omit_script=true") &&
    jq -e '.html != null' <<< "$body" > /dev/null 2>&1; then
    jq '{source: "oembed", post: {url, author_name, author_url, html}}' <<< "$body"
    exit 0
fi

echo "all sources failed for post $ID (deleted, private, or services down)" >&2
exit 1
