# x-read

[日本語](README_ja.md)

Read posts on X (formerly Twitter). Posts whose URL or ID is known are read through free fetch services, and the pay-per-use X API is used only for search and for your own bookmarks and likes.

Use it when you ask "read this post", "search X for ...", or "fetch my bookmarks", or when the content of an x.com post URL is needed in the middle of a task. It is not for writing actions such as posting, liking, or following.

## Usage

- "Read and summarize this post: `https://x.com/user/status/1234567890`"
- "Read the rest of this thread too"
- "Search X for recent posts about agent skills"
- "Fetch my five most recent bookmarks"

## Behavior

- Reads posts whose URL or ID is known with `scripts/read_post.sh`, which tries FxTwitter, vxTwitter, and the official oEmbed endpoint in that order. It does not call the X API.
- The fields returned depend on the source. FxTwitter returns the most: view counts, the quoted post, media URLs, articles and threads. oEmbed returns only the text and the author.
- Searches with `scripts/xapi_read.sh search`. It fetches the 10 newest posts from the past year and runs one search per language for Japanese, English, and Chinese.
- Narrows the search period with `--start-time` and `--end-time`. `--since-id` fetches only posts newer than the previous search, and `--next-token` fetches the next page.
- Fetches your own bookmarks and likes with `scripts/xapi_read.sh bookmarks` and `likes`.
- Requests only post objects from the X API, because requesting author details along with them may be billed as additional reads. Posts whose author name or images are needed are read with `read_post.sh`.
- Searches a language again with different terms when it returned no posts, because an empty search costs nothing.
- Before fetching a next page, searching with a larger count or different terms, or doing a read this skill does not cover, it tells the user the number of posts and the cost and gets their agreement.

## Cost

The X API is pay-per-use and charges by the number of posts returned. Prices can change, so check the [X API pricing page](https://docs.x.com/x-api/getting-started/pricing) for current rates.

| Operation                            | Approximate cost |
| ------------------------------------ | ---------------- |
| Read a post whose URL or ID is known | Free             |
| Search (10 posts per search)         | $0.05            |
| Your own bookmarks and likes         | $0.001 per post  |

## Dependencies

- `curl`, `jq`
- For search, bookmarks, and likes: an authenticated [`xurl`](https://github.com/xdevplatform/xurl) and an X API app with purchased credits
- Reading from a URL depends on the third-party services [FxTwitter](https://github.com/FxEmbed/FxEmbed) and [vxTwitter](https://github.com/dylanpdx/BetterTwitFix). When both are down, it reads only the text and the author through the official oEmbed endpoint

See [SKILL.md](SKILL.md) for the full procedure.
