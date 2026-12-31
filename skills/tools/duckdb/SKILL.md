---
name: duckdb
description: CSV、JSONL、Parquetなどのデータファイル (S3上のものも) を調べる、集計する、変換するときは、最初に必ず読み込む。DuckDBの構文や仕様を確認するときにも使う。ファイルの編集や、設定のJSONから値を読むだけなら要らない。
---

# duckdb

データファイルの調査、集計、結合、変換は、PythonやawkのscriptではなくDuckDB CLIで行う。S3やHTTPSのファイルも、ダウンロードせずに読む。

- 集計の前に `DESCRIBE` で列と型を確かめる。型が `JSON` の列は値の型が揃っていないので、`json_type()` で内訳を見る。
- DuckDBに機能が無いと答える前と、構文や引数に確信が無いときは、推測で試さずに [references/docs-search.md](references/docs-search.md) の手順で公式docsを検索する。
- 座標系の付いた地理データを `FORMAT GDAL` で書き出すときは、`LOAD spatial;` の後に `SET geometry_always_xy = true;` を実行する。
- 入力ファイルは上書きせず、別のパスに書き出す。
