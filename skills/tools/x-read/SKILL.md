---
name: x-read
description: X (Twitter) の投稿、検索結果、自分のブックマークといいねを読む。投稿のURLの内容が必要なときにも使う。投稿などの書き込みには使わない。
---

# x-read

URLかIDが分かっている投稿は無料の`read_post.sh`で読む。従量課金のX APIは、検索と自分のブックマーク・いいねにだけ使う。`xurl read`・`xurl search`・`xurl bookmarks`・`xurl likes`は直接実行せず、x.comの投稿をWebFetchやブラウザで開くこともしない。

```bash
bash "<skill-dir>/scripts/read_post.sh" [--thread] <URLかID>                                      # 無料。--thread でスレッドの続きも読む
bash "<skill-dir>/scripts/xapi_read.sh" search '<検索語>' [件数] [引数]                            # 1件0.005ドル。過去1年を新しい順に返す
bash "<skill-dir>/scripts/xapi_read.sh" search '("agent skills" OR エージェントスキル) lang:ja -is:retweet -is:reply'
bash "<skill-dir>/scripts/xapi_read.sh" bookmarks [件数]                                           # 1件0.001ドル
bash "<skill-dir>/scripts/xapi_read.sh" likes [件数]                                               # 1件0.001ドル。5件から
```

件数を省略すると10件になる。検索の期間や続きを指定する引数は、`xapi_read.sh`を引数なしで実行すると表示される。`bookmarks`と`likes`は投稿日時の順には並ばず、実行時にユーザーID取得の課金(0.01ドル、同日中は再課金なし)が発生する。

- X APIの結果には投稿者の名前や画像が無い。必要な投稿は `read_post.sh` で読む。
- `xurl`の認証が切れていたら、ユーザーに`xurl auth oauth2`の実行を頼んで止まる。
- `read_post.sh` の結果に必要な項目が無いか `null` なら、取れなかったと報告し、X APIで取り直さない。すべての取得元が失敗したら、投稿が削除されたか非公開だと伝える。
- 上のコマンドに無い読み取り (引用や返信の一覧など) は、件数と費用をユーザーに伝えて同意を得てから、X APIで行う。

## 検索

- 日本語・英語・中国語を、語句を訳して言語ごとに1回ずつ検索する。言語は`lang:ja`・`lang:en`・`lang:zh`で指定する(`lang:zh-CN`・`lang:zh-TW`は0件、`lang:`単体では検索不可)。関連語は`OR`を括弧`(...)`で括ってまとめ、`-is:retweet -is:reply`を付け、クエリ全体はシングルクォートで囲む。
- 件数は、ユーザーが数を指定したときだけ増やす。「網羅的に」は件数の指定ではない。
- 0件だった言語は、費用がかからないので、語句を変えて2回まで検索し直す。それでも0件なら、試した語句を報告する。
- 結果が返った言語は、そこで検索を終える。続きのページや別の語句の検索が要るときは、得られた結果を報告し、追加の件数と費用を伝えて同意を得てから行う。続きを読むときは、件数を増やして取り直すと二重課金になり得るため、`--next-token`を使う。
- 検索は1つずつ順に実行する。APIの上限が1秒に1回である。
