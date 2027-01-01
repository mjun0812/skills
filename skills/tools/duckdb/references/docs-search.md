# DuckDBのdocsを検索する

公式の全文検索indexを `~/.duckdb/docs/` にcacheし、2日より古ければ取り直す。

```bash
mkdir -p "$HOME/.duckdb/docs"
F="$HOME/.duckdb/docs/duckdb-docs.duckdb"
if [ ! -f "$F" ] || [ $(( ($(date +%s) - $(stat -f %m "$F" 2>/dev/null || stat -c %Y "$F")) / 86400 )) -gt 2 ]; then
    duckdb -c "
INSTALL httpfs; INSTALL fts; LOAD httpfs;
ATTACH 'https://duckdb.org/data/docs-search.duckdb' AS remote (READ_ONLY);
ATTACH '$F.tmp' AS tmp (STORAGE_VERSION 'v1.5.0');
COPY FROM DATABASE remote TO tmp;
" && mv "$F.tmp" "$F"
fi
```

indexの取得にはduckdb 2.0以降が要る。cacheは1.5でも読める。duckdb 1.5で更新すると`ATTACH`が`IO Error`になるが、既存のcacheが残っていればそのまま検索に使える。

検索語は関数名・SQLのキーワード・名詞だけにする。結果が無ければ1〜2語に減らし、それでも無ければ https://duckdb.org/docs を直接参照する。

```bash
duckdb "$HOME/.duckdb/docs/duckdb-docs.duckdb" -readonly -json -c "
INSTALL fts; LOAD fts;
SELECT page_title, section, url, text, score
FROM (
  SELECT *, fts_main_docs_chunks.match_bm25(chunk_id, 'union_by_name read_csv') AS score
  FROM docs_chunks
  WHERE version <> 'blog'  -- blog記事も探すときは外す
)
WHERE score IS NOT NULL
ORDER BY score DESC
LIMIT 5;
"
```

`score` は副問合せの中で求める。duckdb 2.0では、`match_bm25` の別名を同じ `SELECT` の `WHERE` で参照するとBinder Errorになる。

indexは最新版のdocsだけを含む。手元のduckdbが古ければ、見つけた関数があるかを `duckdb_functions()` で確かめる。
