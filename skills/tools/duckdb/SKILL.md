---
name: duckdb
description: CSV、JSONL、Parquetなどのデータファイル (S3上のものも) を調べる、集計する、変換するときは、最初に必ず読み込む。DuckDBの構文や仕様を確認するときにも使う。ファイルの編集や、設定のJSONから値を読むだけなら要らない。
---

# duckdb

データファイルの調査、集計、結合、変換は、PythonやawkのscriptではなくDuckDB CLIで行う。

- 集計の前に `DESCRIBE` で列と型を確かめる。型が `JSON` の列は値の型が揃っていないので、`json_type()` で内訳を見る。
- 出力は`-csv`か`-markdown`にし、`LIMIT`や集計で行数を絞る。
- DuckDBに機能が無いと答える前と、構文や引数に確信が無いときは、推測で試さずに [references/docs-search.md](references/docs-search.md) の手順で公式docsを検索する。
- Excel・SQLite・地理データ・Avroを読み書きする前に、[形式ごとの拡張と指定](references/formats.md)を確認する。
- S3・R2・GCS・HTTPSのファイルは[リモートの読み方](references/remote.md)に従い、URLから直接読む。
- 入力ファイルは上書きせず、別のパスに書き出す。

## よく使う指定

- 列が異なる複数CSVの結合: `read_csv('results/*.csv', union_by_name = true)`
- 複数ファイル横断時のファイル名付与: `read_json('data/*.jsonl', filename = true)` (`read_csv` / `read_parquet`でも同様)
- `JSON`型の配列要素の展開: `unnest(from_json(col, '["json"]'))` (`WHERE json_type(col) = 'ARRAY'`で絞る)
- JSONLへの書き出し: `COPY (FROM 'in.parquet') TO 'out.jsonl' (FORMAT json);`
