# x-read

[English](README.md)

X (旧Twitter)の投稿を読む。URLかIDが分かっている投稿は無料の取得サービスで読み、従量課金のX APIは検索と自分のブックマーク・いいねにだけ使う。

「このポストを読んで」「Xで〜を検索して」「ブックマークを取得して」と頼むときや、作業の途中でx.comの投稿URLの内容を読むときに使う。投稿・いいね・フォローなどの書き込みには使わない。

## 使い方

- 「このポストを読んで要約して: `https://x.com/user/status/1234567890`」
- 「このスレッドの続きも読んで」
- 「Xでagent skillsについて最近の投稿を検索して」
- 「ブックマークを新しいものから5件取ってきて」

## 動作

- URLかIDが分かっている投稿は、`scripts/read_post.sh` がFxTwitter、vxTwitter、公式oEmbedの順に試して読む。X APIは使わない。
- 取得元によって含まれる項目が変わる。FxTwitterは表示数、引用元、画像・動画のURL、記事、スレッドまで返し、oEmbedは本文と投稿者だけを返す。
- 検索は `scripts/xapi_read.sh search` で行う。過去1年の投稿から新しい順に10件を取得し、日本語・英語・中国語を言語ごとに1回ずつ検索する。
- 検索の期間は `--start-time` と `--end-time` で絞れる。`--since-id` で前回以降の投稿だけを取得でき、`--next-token` で続きのページを取得できる。
- 自分のブックマークといいねは `scripts/xapi_read.sh bookmarks` と `likes` で取得する。
- X APIには投稿だけを要求する。投稿者の情報を一緒に要求すると、その分も課金され得るためである。投稿者の名前や画像が必要な投稿は、`read_post.sh` で読む。
- 結果が0件だった言語は、費用がかからないので、語句を変えて検索し直す。
- 続きのページ、件数を増やす検索、語句を変えた検索、このskillが扱わない読み取りは、取得する件数と費用をユーザーに伝えて同意を得てから行う。

## 費用

X APIは従量課金で、返ってきた投稿の数で決まる。料金は変わり得るので、最新の値は[X APIの料金ページ](https://docs.x.com/x-api/getting-started/pricing)で確かめる。

| 操作                            | 費用の目安   |
| ------------------------------- | ------------ |
| URLかIDが分かっている投稿を読む | 無料         |
| 検索(1回で10件)                 | 0.05ドル     |
| 自分のブックマーク、いいね      | 1件0.001ドル |

## 依存

- `curl`、`jq`
- 検索とブックマーク・いいねの取得には、認証済みの [`xurl`](https://github.com/xdevplatform/xurl) と、クレジットを購入済みのX APIのアプリ
- URLから読む機能は、第三者のサービスである [FxTwitter](https://github.com/FxEmbed/FxEmbed) と [vxTwitter](https://github.com/dylanpdx/BetterTwitFix) に依存する。どちらも止まっているときは、公式oEmbedで本文と投稿者だけを読む

手順の詳細は[SKILL.md](SKILL.md)を参照。
