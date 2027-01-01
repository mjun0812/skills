---
name: duckdb
description: CSV、JSONL、Parquetなどのデータファイル (S3上のものも) を調べる、集計する、変換するときは、最初に必ず読み込む。DuckDBの構文や仕様を確認するときにも使う。ファイルの編集や、設定のJSONから値を読むだけなら要らない。
---

# duckdb

データファイルの調査、集計、結合、変換は、PythonやawkのscriptではなくDuckDB CLIで行う。

- 集計の前に `DESCRIBE` で列と型を確かめる。型が `JSON` の列は値の型が揃っていないので、`json_type()` で内訳を見る。
- DuckDBに機能が無いと答える前と、構文や引数に確信が無いときは、推測で試さずに [references/docs-search.md](references/docs-search.md) の手順で公式docsを検索する。
- Excel・SQLite・地理データ・Avroを読み書きする前に、[形式ごとの拡張と指定](references/formats.md)を確認する。
- S3・R2・GCS・HTTPSのファイルは[リモートの読み方](references/remote.md)に従い、URLから直接読む。
- 入力ファイルは上書きせず、別のパスに書き出す。
